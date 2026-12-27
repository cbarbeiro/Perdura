import Foundation
import Testing

@testable import Perdura

@MainActor
struct LibraryTests {
    private let files = TestSupport.newFiles()

    private func open() -> Library {
        let library = Library(files: files)
        library.load()
        return library
    }

    private var list: URL { files.directory.appending(path: "library.json") }

    @Test
    func startsWithAreasAndNothingElse() {
        let library = open()
        #expect(library.state == .ready)
        #expect(library.areas.count == 6)
        #expect(library.purchases.isEmpty)
    }

    @Test
    func keepsPurchasesAndPhotos() throws {
        let photo = TestSupport.plainPhoto()
        try open().save(TestSupport.purchase(), adding: [photo])

        let library = open()
        let saved = try #require(library.purchases.first)
        #expect(saved.name == "Kettle")
        let id = try #require(saved.photoIDs.first)
        #expect(try Data(contentsOf: files.photoURL(id)) == photo)
    }

    @Test
    func keepsEveryDetail() throws {
        let library = open()
        var purchase = TestSupport.purchase()
        purchase.shop = "Loja Exemplo"
        purchase.price = Decimal(string: "549.90", locale: Locale(identifier: "en_US_POSIX"))
        purchase.deliveredOn = TestSupport.day("2026-03-10")
        purchase.warranty = .until(TestSupport.day("2028-02-29"))
        purchase.areaID = library.areas.first?.id
        purchase.serialNumber = "SN-1"
        purchase.notes = "In the garage"
        purchase.documentNumber = "FR 2026/15"
        purchase.atcud = "ABCD1234-15"
        purchase.shopTaxID = "501234567"
        try library.save(purchase)
        #expect(open().purchases == [purchase])
    }

    @Test
    func protectsEveryFile() throws {
        let library = open()
        try library.save(TestSupport.purchase(), adding: [TestSupport.plainPhoto()])
        let id = try #require(library.purchases.first?.photoIDs.first)

        // The Simulator does not keep the protection: it gives one fixed answer for every file, even
        // for this one, which is set to complete. So there the comparison proves nothing, and only a
        // run on an iPhone does.
        let control = TestSupport.newFolder()
        try Data().write(to: control)
        try FileManager.default.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: control.path())
        let expected = try protection(of: control)
        for url in [list, files.photoURL(id)] {
            #expect(try protection(of: url) == expected)
            #if !targetEnvironment(simulator)
            #expect(try protection(of: url) == .complete)
            #endif
        }
    }

    private func protection(of url: URL) throws -> URLFileProtection? {
        try url.resourceValues(forKeys: [.fileProtectionKey]).fileProtection
    }

    @Test
    func changesAPurchaseInPlace() throws {
        let library = open()
        var purchase = TestSupport.purchase()
        try library.save(purchase, adding: [TestSupport.plainPhoto()])
        let photoID = try #require(library.purchases.first?.photoIDs.first)

        purchase.name = "Teapot"
        try library.save(purchase)
        #expect(library.purchases.map(\.name) == ["Teapot"])
        #expect(!files.hasPhoto(photoID))
    }

    @Test
    func deletesAPurchaseWithItsPhotos() throws {
        let library = open()
        let purchase = TestSupport.purchase()
        try library.save(purchase, adding: [TestSupport.plainPhoto()])
        let photoID = try #require(library.purchases.first?.photoIDs.first)
        try library.delete(purchase.id)
        #expect(!files.hasPhoto(photoID))
        #expect(open().purchases.isEmpty)
    }

    @Test
    func deletingAnAreaKeepsItsPurchases() throws {
        let library = open()
        let area = try #require(library.areas.first)
        var purchase = TestSupport.purchase()
        purchase.areaID = area.id
        try library.save(purchase)
        try library.deleteArea(area.id)
        #expect(library.areas.count == 5)
        #expect(library.purchases.first?.areaID == nil)
        #expect(library.purchases.count == 1)
    }

    @Test
    func clearsPhotosNobodyUses() throws {
        try open().save(TestSupport.purchase())
        let orphan = try files.savePhoto(TestSupport.plainPhoto())
        _ = open()
        #expect(!files.hasPhoto(orphan))
    }

    @Test
    func neverWritesOverAListItCannotRead() throws {
        try open().save(TestSupport.purchase(), adding: [TestSupport.plainPhoto()])
        let photoID = try #require(open().purchases.first?.photoIDs.first)
        let damaged = Data("{ damaged".utf8)
        try damaged.write(to: list)

        let library = open()
        #expect(library.state == .failed(.unreadable))
        #expect(throws: Library.Problem.self) { try library.save(TestSupport.purchase("New")) }
        #expect(try Data(contentsOf: list) == damaged)
        #expect(files.hasPhoto(photoID))
    }

    @Test
    func refusesAListFromALaterVersion() throws {
        try open().save(TestSupport.purchase())
        try Data("{\"version\": 99, \"other\": true}".utf8).write(to: list)
        #expect(open().state == .failed(.newerVersion))
    }

    /// A photo's name comes from its identifier, so a changed list must not be able to point elsewhere.
    @Test
    func refusesAListWhosePhotoIsAPath() throws {
        let library = open()
        try library.save(TestSupport.purchase(), adding: [TestSupport.plainPhoto()])
        let photoID = try #require(library.contents.photoIDs.first)
        let list = String(decoding: try JSONEncoder().encode(library.contents), as: UTF8.self)
        let changed = list.replacing(photoID.uuidString, with: "..\\/..\\/settings")
        #expect(changed != list)
        #expect(throws: DecodingError.self) { try LibraryFiles.decode(Data(changed.utf8)) }
    }

    @Test
    func aFailedSaveChangesNothing() throws {
        let library = open()
        try library.save(TestSupport.purchase("First"))
        // A folder where the list should be makes the next write fail.
        try FileManager.default.removeItem(at: list)
        try FileManager.default.createDirectory(at: list.appending(path: "in the way"), withIntermediateDirectories: true)
        #expect(throws: (any Error).self) {
            try library.save(TestSupport.purchase("Second"), adding: [TestSupport.plainPhoto()])
        }
        #expect(library.purchases.map(\.name) == ["First"])
        let photos = try FileManager.default.contentsOfDirectory(atPath: files.directory.appending(path: "Photos").path())
        #expect(photos.isEmpty)
    }

    @Test
    func recoversFromARestoreCutOffHalfway() throws {
        try open().save(TestSupport.purchase("Kept"))
        // The app stopped after the old library was moved aside and before the new one arrived.
        let aside = files.directory.deletingLastPathComponent().appending(path: "Receipts-old")
        try FileManager.default.moveItem(at: files.directory, to: aside)
        #expect(open().purchases.map(\.name) == ["Kept"])
        #expect(!FileManager.default.fileExists(atPath: aside.path()))
    }

    @Test
    func finishesARestoreCutOffBeforeTheLastStep() throws {
        // Both are there: the new library had arrived, and only the old one's deletion was missing.
        try open().save(TestSupport.purchase("New"))
        let aside = files.directory.deletingLastPathComponent().appending(path: "Receipts-old")
        try FileManager.default.copyItem(at: files.directory, to: aside)
        #expect(open().purchases.map(\.name) == ["New"])
        #expect(!FileManager.default.fileExists(atPath: aside.path()))
    }

    @Test
    func aRestoreThatCannotBeReadLeavesTheLibraryAlone() throws {
        let library = open()
        try library.save(TestSupport.purchase("Kept"), adding: [TestSupport.plainPhoto()])
        #expect(throws: LibraryFiles.Problem.nothingStaged) { try library.replaceWithStaging() }

        try files.staging.save(LibraryContents(areas: [], purchases: []))
        try Data("{ damaged".utf8).write(to: files.staging.directory.appending(path: "library.json"))
        #expect(throws: (any Error).self) { try library.replaceWithStaging() }
        #expect(library.purchases.map(\.name) == ["Kept"])
        #expect(open().purchases.map(\.name) == ["Kept"])
        #expect(files.hasPhoto(try #require(library.contents.photoIDs.first)))
    }

    @Test
    func aRestoreWithoutAllItsPhotosLeavesTheLibraryAlone() throws {
        let library = open()
        try library.save(TestSupport.purchase("Kept"), adding: [TestSupport.plainPhoto()])
        var other = TestSupport.purchase("Restored")
        other.photoIDs = [try files.staging.savePhoto(TestSupport.plainPhoto()), UUID()]
        try files.staging.save(LibraryContents(areas: [], purchases: [other]))

        #expect(throws: LibraryFiles.Problem.incompleteStaging) { try library.replaceWithStaging() }
        #expect(library.purchases.map(\.name) == ["Kept"])
        #expect(files.hasPhoto(try #require(library.contents.photoIDs.first)))
    }

    @Test
    func unlockingAgainLeavesARestoreUnderWayAlone() throws {
        try open().save(TestSupport.purchase())
        try Data("{ damaged".utf8).write(to: list)
        let library = Library(files: files)
        library.open()
        #expect(library.state == .failed(.unreadable))

        // The user restores from the failure screen, leaves the app halfway and unlocks it again.
        let photoID = try files.staging.savePhoto(TestSupport.plainPhoto())
        library.open()
        #expect(files.staging.hasPhoto(photoID))
        #expect(library.state == .failed(.unreadable))
    }

    @Test
    func aRestoreThatFailsBringsBackALibrarySetAside() throws {
        let library = open()
        try library.save(TestSupport.purchase("Kept"), adding: [TestSupport.plainPhoto()])
        let photoID = try #require(library.contents.photoIDs.first)
        // As if the restore had moved the library aside and could not move it back.
        let aside = files.directory.deletingLastPathComponent().appending(path: "Receipts-old")
        try FileManager.default.moveItem(at: files.directory, to: aside)
        #expect(throws: LibraryFiles.Problem.nothingStaged) { try library.replaceWithStaging() }

        #expect(library.state == .ready)
        try library.save(TestSupport.purchase("Later"))
        #expect(open().purchases.map(\.name) == ["Kept", "Later"])
        #expect(files.hasPhoto(photoID))
    }

    @Test
    func aSecondFailedRestoreKeepsALibrarySetAside() throws {
        try open().save(TestSupport.purchase("Kept"), adding: [TestSupport.plainPhoto()])
        // As if an earlier restore had moved the library aside and could not move it back.
        let parent = files.directory.deletingLastPathComponent()
        try FileManager.default.moveItem(at: files.directory, to: parent.appending(path: "Receipts-old"))
        try files.staging.save(LibraryContents(areas: [], purchases: []))

        // Nothing can be moved, so the next restore fails as well.
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: parent.path())
        #expect(throws: (any Error).self) { try files.replaceWithStaging() }
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: parent.path())

        let library = open()
        #expect(library.purchases.map(\.name) == ["Kept"])
        #expect(files.hasPhoto(try #require(library.contents.photoIDs.first)))
    }

    @Test
    func neverStoresAListItCouldNotReadBack() throws {
        let library = open()
        try library.save(TestSupport.purchase("Kept"))
        let before = try Data(contentsOf: list)
        var contents = library.contents
        contents.version = LibraryContents.currentVersion + 1
        #expect(throws: LibraryFiles.Problem.newerVersion) { try files.save(contents) }
        #expect(try Data(contentsOf: list) == before)
    }

    @Test
    func aWarrantyWithoutEndInSightCanBeReadBack() throws {
        let library = open()
        let draft = PurchaseDraft(library: library, areaID: nil)
        draft.name = "Pan with a lifetime warranty"
        draft.term = .otherDate
        draft.endsOn = Date(timeIntervalSince1970: 32_500_000_000)
        #expect(draft.save())
        #expect(open().purchases.first?.warrantyEnd == TestSupport.day("2200-12-31"))
    }

    @Test
    func remembersTheNameOfAShop() throws {
        let library = open()
        var purchase = TestSupport.purchase()
        purchase.shop = "Loja Exemplo"
        purchase.shopTaxID = "501234567"
        try library.save(purchase)
        #expect(library.shopName(taxID: "501234567") == "Loja Exemplo")
        #expect(library.shopName(taxID: "509999999") == nil)
    }
}
