import Foundation

/// The library's files: one list and one folder of photos.
///
/// Every file has complete protection: iOS encrypts it with a key that exists only while the
/// iPhone is unlocked. The files are part of the iPhone's own backup, on purpose: a lost iPhone
/// must not mean lost receipts.
struct LibraryFiles: Sendable {
    enum Problem: Error {
        /// The files were written by a later version of the app.
        case newerVersion
        case nothingStaged
        /// The staged list names a photo that is not with it.
        case incompleteStaging
    }

    /// The folder that holds everything.
    let directory: URL

    /// The app's real library.
    static let live = LibraryFiles(directory: .applicationSupportDirectory.appending(path: "Receipts"))

    private var list: URL { directory.appending(path: "library.json") }
    private var photos: URL { directory.appending(path: "Photos") }

    // MARK: - The list

    /// Reads the list.
    ///
    /// - Returns: The list, or nothing when none was ever saved. Any other failure is thrown, so that
    ///   a list that cannot be read is never taken for an empty one and written over.
    func load() throws -> LibraryContents? {
        let data: Data
        do {
            data = try Data(contentsOf: list)
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        }
        return try Self.decode(data)
    }

    /// Writes the list in one step: after a failure, the earlier one is still there. A list that
    /// could not be read back never replaces one that can.
    func save(_ contents: LibraryContents) throws {
        let data = try JSONEncoder().encode(contents)
        _ = try Self.decode(data)
        try makeFolders()
        try data.write(to: list, options: [.atomic, .completeFileProtection])
    }

    /// Reads a stored list, refusing one from a later version of the app.
    static func decode(_ data: Data) throws -> LibraryContents {
        struct Header: Decodable {
            let version: Int
        }
        let decoder = JSONDecoder()
        guard try decoder.decode(Header.self, from: data).version <= LibraryContents.currentVersion else {
            throw Problem.newerVersion
        }
        return try decoder.decode(LibraryContents.self, from: data)
    }

    // MARK: - The photos

    func photoURL(_ id: UUID) -> URL {
        photos.appending(path: id.uuidString + ".jpg")
    }

    func savePhoto(_ data: Data, id: UUID = UUID()) throws -> UUID {
        try makeFolders()
        try data.write(to: photoURL(id), options: [.atomic, .completeFileProtection])
        return id
    }

    func hasPhoto(_ id: UUID) -> Bool {
        Self.exists(photoURL(id))
    }

    func deletePhoto(_ id: UUID) {
        try? FileManager.default.removeItem(at: photoURL(id))
    }

    /// Deletes photos no purchase refers to, such as one left behind when the app was stopped
    /// halfway through a change.
    func deletePhotos(except kept: Set<UUID>) {
        let names = Set(kept.map { photoURL($0).lastPathComponent })
        let found = try? FileManager.default.contentsOfDirectory(at: photos, includingPropertiesForKeys: nil)
        for file in found ?? [] where !names.contains(file.lastPathComponent) {
            try? FileManager.default.removeItem(at: file)
        }
    }

    // MARK: - Restoring

    /// Where a restored library is put together before it takes the place of this one.
    var staging: LibraryFiles { sibling("-new") }

    /// Where this library waits while a restored one takes its place.
    private var previous: LibraryFiles { sibling("-old") }

    /// Puts the staged library in the place of this one. If that fails, or the staged one cannot be
    /// read or lacks a photo, this one stays.
    func replaceWithStaging() throws {
        guard let staged = try staging.load() else { throw Problem.nothingStaged }
        guard staged.photoIDs.allSatisfy(staging.hasPhoto) else { throw Problem.incompleteStaging }
        let manager = FileManager.default
        // With no library in place, one set aside earlier is the only one: it stays until the end.
        if Self.exists(directory) {
            previous.deleteAll()
            try manager.moveItem(at: directory, to: previous.directory)
        }
        do {
            try manager.moveItem(at: staging.directory, to: directory)
        } catch {
            if Self.exists(previous.directory) {
                try manager.moveItem(at: previous.directory, to: directory)
            }
            throw error
        }
        previous.deleteAll()
    }

    /// Tidies up after a restore that was cut off, bringing the earlier library back if it was the
    /// only one left.
    func finishInterruptedRestore() throws {
        if Self.exists(previous.directory) {
            if Self.exists(directory) {
                previous.deleteAll()
            } else {
                try FileManager.default.moveItem(at: previous.directory, to: directory)
            }
        }
        staging.deleteAll()
    }

    func deleteAll() {
        try? FileManager.default.removeItem(at: directory)
    }

    private func sibling(_ suffix: String) -> LibraryFiles {
        let name = directory.lastPathComponent + suffix
        return LibraryFiles(directory: directory.deletingLastPathComponent().appending(path: name))
    }

    private func makeFolders() throws {
        try FileManager.default.createDirectory(
            at: photos,
            withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.complete]
        )
    }

    private static func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
    }
}
