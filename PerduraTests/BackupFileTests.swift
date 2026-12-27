import Foundation
import Testing

@testable import Perdura

@MainActor
struct BackupFileTests {
    private let library = TestSupport.newLibrary()
    private let target = TestSupport.newFiles()
    private let code = RecoveryCode.random()
    private let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).perdura")

    /// Saves two purchases, one with two photos, and backs them up.
    private func makeBackup() async throws -> Data {
        try library.save(
            TestSupport.purchase("Secret kettle"),
            adding: [TestSupport.plainPhoto(), TestSupport.plainPhoto(width: 30)]
        )
        try library.save(TestSupport.purchase("Lamp"))
        let missing = try await BackupFile.write(library.contents, from: library.files, to: url, code: code)
        #expect(missing == 0)
        return try Data(contentsOf: url)
    }

    private func read(_ data: Data, with other: RecoveryCode? = nil) async throws -> BackupFile.Manifest {
        try data.write(to: url)
        return try await BackupFile.read(url, code: other ?? code, into: target)
    }

    @Test
    func bringsEverythingBack() async throws {
        let manifest = try await read(makeBackup())
        #expect(manifest.contents == library.contents)
        #expect(try target.load() == library.contents)
        for id in library.contents.photoIDs {
            #expect(try Data(contentsOf: target.photoURL(id)) == Data(contentsOf: library.files.photoURL(id)))
        }
    }

    @Test
    func saysNothingInTheOpen() async throws {
        let data = try await makeBackup()
        #expect(data.range(of: Data("Secret".utf8)) == nil)
        #expect(data.range(of: Data("JFIF".utf8)) == nil)
        #expect(data.range(of: Data(code.characters.utf8)) == nil)
    }

    @Test
    func isDifferentEachTime() async throws {
        let first = try await makeBackup()
        try FileManager.default.removeItem(at: url)
        _ = try await BackupFile.write(library.contents, from: library.files, to: url, code: code)
        let second = try Data(contentsOf: url)
        #expect(first[8..<24] != second[8..<24])
    }

    @Test
    func refusesAnotherCode() async throws {
        let data = try await makeBackup()
        await #expect(throws: BackupFile.Problem.wrongCode) { try await read(data, with: .random()) }
        #expect(!FileManager.default.fileExists(atPath: target.directory.path()))
    }

    @Test
    func noticesAnyChange() async throws {
        let data = try await makeBackup()
        // One changed bit in the salt, the first length, the first nonce, the list, and the last
        // photo's seal.
        for position in [10, 27, 30, 60, data.count - 5] {
            var changed = data
            changed[position] ^= 1
            await #expect(throws: BackupFile.Problem.self) { try await read(changed) }
            #expect(!FileManager.default.fileExists(atPath: target.directory.path()))
        }
    }

    @Test
    func noticesMissingAndExtraParts() async throws {
        let data = try await makeBackup()
        await #expect(throws: BackupFile.Problem.damaged) { try await read(data.dropLast(1)) }
        await #expect(throws: BackupFile.Problem.damaged) { try await read(data.prefix(data.count / 2)) }
        await #expect(throws: BackupFile.Problem.damaged) { try await read(data + Data([0])) }

        // Without its last part, exactly: every part left is still sound.
        var starts: [Int] = []
        var position = 24
        while position < data.count {
            starts.append(position)
            position += 4 + data[position..<position + 4].reduce(0) { ($0 << 8) | Int($1) }
        }
        #expect(starts.count == 3)
        await #expect(throws: BackupFile.Problem.damaged) { try await read(data.prefix(starts[2])) }

        // The two photos in each other's place.
        let swapped = data[..<starts[1]] + data[starts[2]...] + data[starts[1]..<starts[2]]
        await #expect(throws: BackupFile.Problem.damaged) { try await read(Data(swapped)) }
        #expect(!FileManager.default.fileExists(atPath: target.directory.path()))
    }

    @Test
    func refusesOtherFiles() async {
        for data in [Data(), Data("PERDBKP".utf8), Data("PERDURA is a word".utf8), Data(repeating: 7, count: 500)] {
            await #expect(throws: BackupFile.Problem.notABackup) { try await read(data) }
        }
    }

    @Test
    func recognisesALaterForm() async {
        let data = Data("PERDBKP2".utf8) + Data(count: 100)
        await #expect(throws: BackupFile.Problem.newerVersion) { try await read(data) }
        #expect(throws: BackupFile.Problem.newerVersion) { try BackupFile.checkStart(of: url) }
    }

    @Test
    func refusesABackupCutOffAtTheStart() async {
        await #expect(throws: BackupFile.Problem.damaged) { try await read(Data("PERDBKP1abc".utf8)) }
    }

    @Test
    func refusesAnAbsurdLength() async {
        let data = Data("PERDBKP1".utf8) + Data(count: 16) + Data([255, 255, 255, 255]) + Data(count: 100)
        await #expect(throws: BackupFile.Problem.damaged) { try await read(data) }
    }

    @Test
    func leavesOutPhotosThatAreGone() async throws {
        try library.save(TestSupport.purchase(), adding: [TestSupport.plainPhoto(), TestSupport.plainPhoto()])
        let gone = try #require(library.contents.photoIDs.first)
        library.files.deletePhoto(gone)
        let missing = try await BackupFile.write(library.contents, from: library.files, to: url, code: code)
        #expect(missing == 1)
        let manifest = try await BackupFile.read(url, code: code, into: target)
        #expect(manifest.contents.photoIDs == [library.contents.photoIDs[1]])
    }

    @Test
    func recognisesALaterVersion() async throws {
        var contents = library.contents
        contents.version = LibraryContents.currentVersion + 1
        _ = try await BackupFile.write(contents, from: library.files, to: url, code: code)
        await #expect(throws: BackupFile.Problem.newerVersion) {
            try await BackupFile.read(url, code: code, into: target)
        }
    }
}
