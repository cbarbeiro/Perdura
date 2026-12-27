import Foundation
import Testing

@testable import Perdura

/// The whole way of a backup, from one iPhone to another.
@MainActor
final class BackupModelTests {
    /// What one iPhone has.
    @MainActor
    private struct Phone {
        let library = TestSupport.newLibrary()
        let codes = RecoveryCodeStore(service: "com.cbarbeiro.perdura.tests.\(UUID().uuidString)")
        let settings: UserDefaults
        let workFolder = TestSupport.newFolder()

        init() throws {
            settings = try #require(UserDefaults(suiteName: "perdura-tests-\(UUID().uuidString)"))
        }

        func openBackupScreen() -> BackupModel {
            let model = BackupModel(library: library, codes: codes, settings: settings, workFolder: workFolder)
            model.prepare()
            return model
        }
    }

    private let old: Phone
    private let new: Phone
    private let saved = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).perdura")

    init() throws {
        old = try Phone()
        new = try Phone()
    }

    isolated deinit {
        old.codes.delete()
        new.codes.delete()
    }

    /// Makes a backup on the old iPhone and puts it where the user would.
    private func makeBackup() async throws -> RecoveryCode {
        try old.library.save(TestSupport.purchase("From the old iPhone"), adding: [TestSupport.plainPhoto()])
        let model = old.openBackupScreen()
        model.hasSavedCode = true
        await model.makeBackup()
        let file = try #require(model.finishedFile)
        #expect(model.isChoosingPlace)
        try FileManager.default.moveItem(at: file, to: saved)
        model.finishBackup(.success(saved))
        #expect(model.lastBackup != nil)
        #expect(!FileManager.default.fileExists(atPath: old.workFolder.path()))
        return try #require(model.code)
    }

    @Test
    func needsTheCodeSavedFirst() async {
        let model = old.openBackupScreen()
        await model.makeBackup()
        #expect(model.finishedFile == nil)
    }

    /// Gives the same answer each time it is asked for the owner.
    private struct FixedCheck: DeviceOwnerCheck {
        let answer: DeviceOwnerCheckResult

        func run() async -> DeviceOwnerCheckResult { answer }
    }

    @Test(arguments: [(DeviceOwnerCheckResult.confirmed, true), (.refused, false), (.noPasscode, true)])
    func showsTheCodeOnlyToTheOwner(answer: DeviceOwnerCheckResult, isShown: Bool) async {
        let model = BackupModel(
            library: old.library, codes: old.codes, settings: old.settings, workFolder: old.workFolder,
            ownerCheck: FixedCheck(answer: answer)
        )
        #expect(await model.mayShowCode() == isShown)
        // A refusal is not the last word: the owner can press again.
        #expect(await model.mayShowCode() == isShown)
    }

    @Test
    func keepsOneCodePerPhone() {
        #expect(old.openBackupScreen().code == old.openBackupScreen().code)
        #expect(old.openBackupScreen().code != new.openBackupScreen().code)
    }

    @Test
    func asksAgainWhenTheCodeIsNew() {
        // The settings came with the iPhone's own backup; the code could not.
        new.settings.set(true, forKey: SettingsKey.hasSavedCode)
        #expect(!new.openBackupScreen().hasSavedCode)
    }

    @Test
    func restoresOnTheSamePhoneWithoutAskingForTheCode() async throws {
        _ = try await makeBackup()
        let model = old.openBackupScreen()
        try old.library.delete(#require(old.library.purchases.first?.id))
        await model.pick(.success(saved))
        #expect(!model.isAskingForCode)
        #expect(model.isConfirmingRestore)
        #expect(old.library.purchases.isEmpty)
        model.restore()
        #expect(old.library.purchases.map(\.name) == ["From the old iPhone"])
        #expect(model.hasRestored)
    }

    @Test
    func movesToANewPhoneWithTheTypedCode() async throws {
        let code = try await makeBackup()
        try new.library.save(TestSupport.purchase("From the new iPhone"))
        let model = new.openBackupScreen()

        await model.pick(.success(saved))
        #expect(model.isAskingForCode)
        #expect(!model.isConfirmingRestore)

        await model.open(typedCode: "wrong")
        #expect(model.codeProblem != nil)
        await model.open(typedCode: RecoveryCode.random().formatted)
        #expect(model.codeProblem != nil)
        #expect(model.isAskingForCode)

        await model.open(typedCode: code.formatted.lowercased())
        #expect(!model.isAskingForCode)
        model.finishAsking()
        #expect(model.isConfirmingRestore)
        #expect(new.library.purchases.map(\.name) == ["From the new iPhone"])

        model.restore()
        #expect(new.library.state == .ready)
        #expect(new.library.purchases.map(\.name) == ["From the old iPhone"])
        let photoID = try #require(new.library.purchases.first?.photoIDs.first)
        #expect(new.library.files.hasPhoto(photoID))
        // One code for the user to keep, not two.
        #expect(model.code == code)
        #expect(try new.codes.load() == code)
        #expect(model.hasSavedCode)
    }

    @Test
    func keepsACodeTheUserAlreadySavedOnTheNewPhone() async throws {
        let code = try await makeBackup()
        let model = new.openBackupScreen()
        let own = model.code
        model.hasSavedCode = true
        await model.pick(.success(saved))
        await model.open(typedCode: code.formatted)
        model.finishAsking()
        model.restore()
        #expect(model.code == own)
    }

    @Test
    func givingUpLeavesNothingBehind() async throws {
        let code = try await makeBackup()
        try new.library.save(TestSupport.purchase("From the new iPhone"))
        let model = new.openBackupScreen()
        await model.pick(.success(saved))
        await model.open(typedCode: code.formatted)
        model.finishAsking()
        model.cleanUp()
        #expect(new.library.purchases.map(\.name) == ["From the new iPhone"])
        #expect(!FileManager.default.fileExists(atPath: new.workFolder.path()))
        #expect(!FileManager.default.fileExists(atPath: new.library.files.staging.directory.path()))
        model.restore()
        #expect(new.library.purchases.map(\.name) == ["From the new iPhone"])
    }

    @Test
    func rescuesALibraryThatCannotBeRead() async throws {
        let code = try await makeBackup()
        try new.library.save(TestSupport.purchase("Lost"))
        try Data("{ damaged".utf8).write(to: new.library.files.directory.appending(path: "library.json"))
        let library = Library(files: new.library.files)
        library.load()
        #expect(library.state == .failed(.unreadable))

        let model = BackupModel(
            library: library, codes: new.codes, settings: new.settings, workFolder: new.workFolder
        )
        model.prepare()
        model.hasSavedCode = true
        #expect(!model.canMakeBackup)
        await model.makeBackup()
        #expect(model.finishedFile == nil)

        await model.pick(.success(saved))
        await model.open(typedCode: code.formatted)
        model.finishAsking()
        model.restore()
        #expect(library.state == .ready)
        #expect(library.purchases.map(\.name) == ["From the old iPhone"])
    }

    @Test
    func saysWhenPhotosWereLeftOut() async throws {
        try old.library.save(TestSupport.purchase(), adding: [TestSupport.plainPhoto()])
        old.library.files.deletePhoto(try #require(old.library.contents.photoIDs.first))
        let model = old.openBackupScreen()
        model.hasSavedCode = true
        await model.makeBackup()
        model.finishBackup(.success(saved))
        #expect(model.isReportingMissingPhotos)
        #expect(model.missingPhotos == 1)
        #expect(model.problem == nil)
    }

    @Test
    func neverCallsAGoodBackupDamagedWhenTheIPhoneIsAtFault() async throws {
        _ = try await makeBackup()
        // As with a full disk: nothing new can be written beside the library.
        let parent = old.library.files.directory.deletingLastPathComponent().path()
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: parent)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: parent) }

        let model = old.openBackupScreen()
        await model.pick(.success(saved))
        #expect(model.problem?.key.hasPrefix("The backup could not be opened now.") == true)
        #expect(!model.isAskingForCode)
        #expect(!model.isConfirmingRestore)
        #expect(!model.isWorking)
        #expect(old.library.purchases.map(\.name) == ["From the old iPhone"])
        #expect(!FileManager.default.fileExists(atPath: old.workFolder.path()))
    }

    @Test
    func saysWhenABackupReallyIsDamaged() async throws {
        _ = try await makeBackup()
        try Data(contentsOf: saved).dropLast(10).write(to: saved)
        let model = old.openBackupScreen()
        await model.pick(.success(saved))
        #expect(model.problem?.key == "This backup is damaged and cannot be opened.")
    }

    @Test
    func explainsAFileItCannotUse() async throws {
        let other = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).txt")
        try Data("a shopping list, not a backup at all".utf8).write(to: other)
        let model = new.openBackupScreen()
        await model.pick(.success(other))
        #expect(model.problem != nil)
        #expect(!model.isAskingForCode)
        #expect(!model.isConfirmingRestore)
    }
}
