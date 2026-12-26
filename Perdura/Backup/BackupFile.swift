import CryptoKit
import Foundation

/// The encrypted backup: one file with the list and every photo.
///
/// The form of the file:
///
///     8 bytes    "PERDBKP1"
///     16 bytes   salt, new for each file
///     then parts, each with its length (4 bytes, big-endian) and its sealed contents
///
/// The first part is the list, the others the photos in the list's order. Each part is sealed with
/// AES-256-GCM, under a key that HKDF-SHA256 derives from the recovery code and the salt. The
/// header and the part's position are authenticated with it, so a part that was changed, moved,
/// swapped with another file's or left out is noticed. The parts keep memory use low, however many
/// photos there are.
enum BackupFile {
    enum Problem: Error, Equatable {
        case notABackup
        case newerVersion
        /// The code does not open the file, or the file's first part is damaged: the two cannot be
        /// told apart.
        case wrongCode
        case damaged
    }

    /// What the first part holds.
    struct Manifest: Equatable, Codable, Sendable {
        let createdAt: Date
        let contents: LibraryContents
    }

    static let fileExtension = "perdura"

    /// What every version's mark starts with; the last character is the version.
    private static let family = Data("PERDBKP".utf8)
    private static let mark = Data("PERDBKP1".utf8)
    private static let saltLength = 16
    private static let keyPurpose = Data("Perdura backup, version 1".utf8)
    /// Far above any real part; a longer one means a damaged file.
    private static let maximumPart = 64_000_000

    // MARK: - Writing

    /// Writes a backup.
    ///
    /// - Returns: How many photos the list names but the iPhone no longer has; they are left out.
    @concurrent
    static func write(
        _ library: LibraryContents, from files: LibraryFiles, to url: URL, code: RecoveryCode, now: Date = .now
    ) async throws -> Int {
        var contents = library
        let missing = Set(contents.photoIDs.filter { !files.hasPhoto($0) })
        for index in contents.purchases.indices {
            contents.purchases[index].photoIDs.removeAll { missing.contains($0) }
        }

        let salt = SymmetricKey(size: .bits128).withUnsafeBytes { Data($0) }
        let header = mark + salt
        let key = derivedKey(code: code, salt: salt)

        try Data().write(to: url, options: [.withoutOverwriting, .completeFileProtection])
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        try handle.write(contentsOf: header)

        let list = try JSONEncoder().encode(Manifest(createdAt: now, contents: contents))
        try handle.write(contentsOf: sealed(list, position: 0, header: header, key: key))
        for (index, id) in contents.photoIDs.enumerated() {
            try Task.checkCancellation()
            let photo = try Data(contentsOf: files.photoURL(id))
            try handle.write(contentsOf: sealed(photo, position: index + 1, header: header, key: key))
        }
        try handle.synchronize()
        return missing.count
    }

    // MARK: - Reading

    /// Refuses a file that does not start as a backup does, before anything else is done with it.
    static func checkStart(of url: URL) throws {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        try checkMark(handle.read(upToCount: mark.count) ?? Data())
    }

    private static func checkMark(_ start: Data) throws {
        guard start.count >= mark.count, start.prefix(family.count) == family else { throw Problem.notABackup }
        guard start.prefix(mark.count) == mark else { throw Problem.newerVersion }
    }

    /// Opens a backup and puts its contents in an empty library, checking every part on the way.
    ///
    /// Nothing the app already holds is touched; after a failure the empty library is deleted.
    @concurrent
    static func read(_ url: URL, code: RecoveryCode, into files: LibraryFiles) async throws -> Manifest {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }

        let header = try handle.read(upToCount: mark.count + saltLength) ?? Data()
        try checkMark(header)
        guard header.count == mark.count + saltLength else { throw Problem.damaged }
        let key = derivedKey(code: code, salt: Data(header.suffix(saltLength)))
        let manifest = try readManifest(from: handle, header: header, key: key)

        files.deleteAll()
        do {
            for (index, id) in manifest.contents.photoIDs.enumerated() {
                try Task.checkCancellation()
                let photo = try nextPart(from: handle, position: index + 1, header: header, key: key)
                _ = try files.savePhoto(photo, id: id)
            }
            // Anything after the last part was not put there by the app.
            let rest = try handle.read(upToCount: 1) ?? Data()
            guard rest.isEmpty else { throw Problem.damaged }
            try files.save(manifest.contents)
        } catch {
            files.deleteAll()
            throw error
        }
        return manifest
    }

    private static func readManifest(
        from handle: FileHandle, header: Data, key: SymmetricKey
    ) throws -> Manifest {
        struct Header: Decodable {
            struct Contents: Decodable {
                let version: Int
            }
            let contents: Contents
        }
        let list: Data
        do {
            list = try nextPart(from: handle, position: 0, header: header, key: key)
        } catch is CryptoKitError {
            throw Problem.wrongCode
        }
        let decoder = JSONDecoder()
        guard let version = try? decoder.decode(Header.self, from: list).contents.version else {
            throw Problem.damaged
        }
        guard version <= LibraryContents.currentVersion else { throw Problem.newerVersion }
        guard let manifest = try? decoder.decode(Manifest.self, from: list) else { throw Problem.damaged }
        return manifest
    }

    // MARK: - Parts

    private static func sealed(_ contents: Data, position: Int, header: Data, key: SymmetricKey) throws -> Data {
        let box = try AES.GCM.seal(contents, using: key, authenticating: header + bigEndian(position))
        guard let combined = box.combined, combined.count <= maximumPart else { throw Problem.damaged }
        return bigEndian(combined.count) + combined
    }

    /// Reads and opens the next part. A photo that does not open means a damaged file; for the
    /// first part, CryptoKit's own error is passed on, since the code may be the reason.
    private static func nextPart(
        from handle: FileHandle, position: Int, header: Data, key: SymmetricKey
    ) throws -> Data {
        let prefix = try handle.read(upToCount: 4) ?? Data()
        guard prefix.count == 4 else { throw Problem.damaged }
        let length = prefix.reduce(0) { ($0 << 8) | Int($1) }
        guard length > 0, length <= maximumPart else { throw Problem.damaged }
        let combined = try handle.read(upToCount: length) ?? Data()
        guard combined.count == length else { throw Problem.damaged }
        do {
            let box = try AES.GCM.SealedBox(combined: combined)
            return try AES.GCM.open(box, using: key, authenticating: header + bigEndian(position))
        } catch let error as CryptoKitError where position == 0 {
            throw error
        } catch {
            throw Problem.damaged
        }
    }

    /// A number as four bytes, the largest first.
    private static func bigEndian(_ number: Int) -> Data {
        let value = UInt32(clamping: number)
        return Data([24, 16, 8, 0].map { (shift: UInt32) in UInt8(truncatingIfNeeded: value >> shift) })
    }

    private static func derivedKey(code: RecoveryCode, salt: Data) -> SymmetricKey {
        HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: Data(code.characters.utf8)),
            salt: salt,
            info: keyPurpose,
            outputByteCount: 32
        )
    }
}
