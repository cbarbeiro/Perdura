import Foundation
import Observation

/// Makes and restores backups for the backup screen.
@MainActor
@Observable
final class BackupModel {
    /// The user's code, once read from the keychain.
    private(set) var code: RecoveryCode?
    /// Whether the user says they saved the code. Without it a backup is worthless, so none is made.
    var hasSavedCode: Bool {
        didSet { settings.set(hasSavedCode, forKey: SettingsKey.hasSavedCode) }
    }
    private(set) var lastBackup: Date?
    private(set) var isWorking = false

    /// The finished backup, waiting for the user to choose where it goes.
    private(set) var finishedFile: URL?
    var isChoosingPlace = false
    /// Photos the last backup had to leave out.
    private(set) var missingPhotos = 0
    var isReportingMissingPhotos = false

    /// Whether the user must type the code for the picked backup.
    var isAskingForCode = false
    /// Why the typed code was not accepted.
    private(set) var codeProblem: LocalizedStringResource?
    /// What the opened backup holds, waiting for the user's confirmation.
    private(set) var opened: BackupFile.Manifest?
    var isConfirmingRestore = false
    private(set) var hasRestored = false

    var problem: LocalizedStringResource?

    @ObservationIgnored private let library: Library
    @ObservationIgnored private let codes: RecoveryCodeStore
    @ObservationIgnored private let settings: UserDefaults
    @ObservationIgnored private let workFolder: URL
    @ObservationIgnored private let ownerCheck: any DeviceOwnerCheck
    @ObservationIgnored private var isCheckingOwner = false
    @ObservationIgnored private var pickedFile: URL?
    /// The code that opened the picked backup.
    @ObservationIgnored private var openingCode: RecoveryCode?

    init(
        library: Library,
        codes: RecoveryCodeStore = RecoveryCodeStore(),
        settings: UserDefaults = .standard,
        workFolder: URL = .temporaryDirectory.appending(path: "Backup"),
        ownerCheck: any DeviceOwnerCheck = SystemOwnerCheck(reason: "Show the recovery code")
    ) {
        self.library = library
        self.codes = codes
        self.settings = settings
        self.workFolder = workFolder
        self.ownerCheck = ownerCheck
        hasSavedCode = settings.bool(forKey: SettingsKey.hasSavedCode)
        lastBackup = settings.object(forKey: SettingsKey.lastBackup) as? Date
    }

    /// Reads the user's code, making one the first time, and clears what an earlier visit left.
    func prepare() {
        guard code == nil else { return }
        cleanUp()
        do {
            if let saved = try codes.load() {
                code = saved
            } else {
                let new = RecoveryCode.random()
                try codes.save(new)
                // On a new iPhone the settings may come back from its backup, but the code does not:
                // what the user saved then was another code.
                hasSavedCode = false
                code = new
            }
        } catch {
            problem = "The recovery code could not be read. Close Perdura, open it again and retry."
        }
    }

    /// Asks again for the iPhone's owner before the code is shown: it opens every backup, and the app
    /// may have been left open in someone else's hands. Without a passcode there is nothing to ask.
    func mayShowCode() async -> Bool {
        // Nobody answers Face ID in the screen tests.
        if RunContext.isUnderScreenTest { return true }
        guard !isCheckingOwner else { return false }
        isCheckingOwner = true
        defer { isCheckingOwner = false }
        return await ownerCheck.run() != .refused
    }

    // MARK: - Making a backup

    /// Whether the receipts are open. A backup of a library that could not be read would be empty.
    var canMakeBackup: Bool {
        library.state == .ready
    }

    /// Writes the backup to a temporary file, then asks where to put it.
    func makeBackup() async {
        guard let code, hasSavedCode, canMakeBackup, !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            try Self.empty(workFolder)
            let name = "Perdura \(Day(.now).stored).\(BackupFile.fileExtension)"
            let file = workFolder.appending(path: name)
            missingPhotos = try await BackupFile.write(library.contents, from: library.files, to: file, code: code)
            finishedFile = file
            isChoosingPlace = true
        } catch {
            cleanUp()
            problem = "The backup could not be made. Check that the iPhone has free space, keep Perdura open and try again."
        }
    }

    /// Notes whether the finished backup reached the place the user chose.
    func finishBackup(_ result: Result<URL, any Error>) {
        switch result {
        case .success:
            lastBackup = .now
            settings.set(lastBackup, forKey: SettingsKey.lastBackup)
            isReportingMissingPhotos = missingPhotos > 0
        case .failure:
            problem = "The backup could not be saved there. Choose another place."
        }
        cleanUp()
    }

    // MARK: - Restoring one

    /// Takes the file the user picked and tries the code this iPhone already has.
    func pick(_ result: Result<URL, any Error>) async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        hasRestored = false
        do {
            pickedFile = try await Self.copy(result.get(), into: workFolder)
        } catch let reason as BackupFile.Problem {
            fail(reason)
            return
        } catch {
            cleanUp()
            problem = "The file could not be read now. Check that the iPhone has free space and that the file is on it, then try again."
            return
        }
        guard let code else {
            isAskingForCode = true
            return
        }
        await open(with: code, isGuess: true)
        isConfirmingRestore = opened != nil
    }

    /// Opens the picked file with the code the user typed. Once it opens, the question for the code
    /// closes, and `finishAsking()` goes on.
    func open(typedCode: String) async {
        guard !isWorking else { return }
        guard let code = RecoveryCode(typedCode) else {
            codeProblem = "A recovery code has 25 letters and digits."
            return
        }
        isWorking = true
        defer { isWorking = false }
        await open(with: code, isGuess: false)
    }

    /// The question for the code has closed: go on to the confirmation, or give up.
    func finishAsking() {
        codeProblem = nil
        if opened != nil {
            isConfirmingRestore = true
        } else {
            cleanUp()
        }
    }

    /// Replaces the library with the opened backup.
    func restore() {
        guard opened != nil else { return }
        do {
            try library.replaceWithStaging()
            hasRestored = true
            adoptOpeningCode()
        } catch {
            problem = "The backup could not be restored. Your receipts are as they were."
        }
        cleanUp()
    }

    /// Forgets whatever was under way and deletes its files.
    func cleanUp() {
        finishedFile = nil
        pickedFile = nil
        opened = nil
        openingCode = nil
        library.files.staging.deleteAll()
        try? FileManager.default.removeItem(at: workFolder)
    }

    private func open(with code: RecoveryCode, isGuess: Bool) async {
        guard let pickedFile else { return }
        codeProblem = nil
        do {
            opened = try await BackupFile.read(pickedFile, code: code, into: library.files.staging)
            openingCode = code
            isAskingForCode = false
        } catch BackupFile.Problem.wrongCode {
            isAskingForCode = true
            codeProblem = isGuess ? nil : "This code does not open the backup."
        } catch let reason as BackupFile.Problem {
            fail(reason)
        } catch {
            // The iPhone's doing, such as a full disk or a lock halfway. The file itself may be sound,
            // so the user must not be told that it is damaged.
            isAskingForCode = false
            cleanUp()
            problem = "The backup could not be opened now. The file may be fine: check that the iPhone has free space, keep Perdura open and try again."
        }
    }

    /// After a move to a new iPhone, goes on using the code the user already has, so that they never
    /// have to keep two. A code they saved on this iPhone stays.
    private func adoptOpeningCode() {
        guard let openingCode, openingCode != code, !hasSavedCode else { return }
        guard (try? codes.save(openingCode)) != nil else { return }
        code = openingCode
        hasSavedCode = true
    }

    private func fail(_ reason: BackupFile.Problem) {
        isAskingForCode = false
        cleanUp()
        switch reason {
        case .notABackup:
            problem = "This file is not a Perdura backup."
        case .newerVersion:
            problem = "This backup was made by a newer version of Perdura. Update the app first."
        case .wrongCode, .damaged:
            problem = "This backup is damaged and cannot be opened."
        }
    }

    /// Copies the picked file to where the app may go on reading it. Away from the screen's own
    /// thread, because a file in a cloud drive may still have to arrive. Any file can be picked, so
    /// its start is checked first: a long film would fill the iPhone only to be refused.
    @concurrent
    private static func copy(_ source: URL, into folder: URL) async throws -> URL {
        let hasAccess = source.startAccessingSecurityScopedResource()
        defer { if hasAccess { source.stopAccessingSecurityScopedResource() } }
        try BackupFile.checkStart(of: source)
        try empty(folder)
        let copy = folder.appending(path: "picked.\(BackupFile.fileExtension)")
        try FileManager.default.copyItem(at: source, to: copy)
        return copy
    }

    private nonisolated static func empty(_ folder: URL) throws {
        try? FileManager.default.removeItem(at: folder)
        try FileManager.default.createDirectory(
            at: folder,
            withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.complete]
        )
    }
}
