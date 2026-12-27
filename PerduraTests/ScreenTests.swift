import SwiftUI
import Testing
import UIKit

@testable import Perdura

/// Draws the app's screens with made-up purchases and saves the pictures, so that the design can be
/// looked at in every state and look without going through the app by hand.
///
/// The pictures go to `.tmp/ios-build/Perdura/screens/` in the Developer-iOS folder. A test here
/// proves only that a picture was made: someone has to look at it.
@MainActor
@Suite(.serialized)
final class ScreenTests {
    /// The ways a screen is drawn.
    private enum Look: String {
        case light
        case dark
        case largeText = "large-text"
        case largestText = "largest-text"
        case small
        case landscape
        case portuguese

        /// The looks of every screen.
        static let usual: [Look] = [.light, .dark, .largeText, .small]
        /// The looks of the main screens.
        static let all: [Look] = usual + [.largestText, .portuguese]

        /// The size of the window, in points, when it is not the Simulator's own.
        var frame: CGRect? {
            switch self {
            // The smallest iPhone in use.
            case .small: CGRect(x: 0, y: 0, width: 375, height: 667)
            case .landscape: CGRect(x: 0, y: 0, width: 852, height: 393)
            default: nil
            }
        }
    }

    private static let folder = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: ".tmp/ios-build/Perdura/screens")

    /// A window that shows most of a form at once at the largest text size. Taller than about 2,700
    /// points, at three pixels to the point, the picture comes out blank.
    private static let tall = CGRect(x: 0, y: 0, width: 402, height: 2_700)

    /// Whether a picture has been taken: the first one waits longer, because the app is still starting.
    private static var isWarm = false

    /// Settings and a keychain entry of the test's own, never the app's.
    private let suite = "perdura-tests-\(UUID().uuidString)"
    private let settings: UserDefaults
    private let codes = RecoveryCodeStore(service: "com.cbarbeiro.perdura.tests.\(UUID().uuidString)")

    init() throws {
        settings = try #require(UserDefaults(suiteName: suite))
    }

    isolated deinit {
        codes.delete()
        settings.removePersistentDomain(forName: suite)
    }

    // MARK: - The list

    @Test
    func list() async throws {
        try await draw("list", in: Look.all + [.landscape]) { library in
            PurchaseList(library: library, hasNoPasscode: false)
        }
    }

    /// Every kind of row at the largest text size, to see that no text is cut.
    @Test
    func wholeList() async throws {
        try await draw("list-whole", in: [.largestText], frame: Self.tall) { library in
            PurchaseList(library: library, hasNoPasscode: false)
        }
    }

    /// The last purchase has to come out from behind the bar at the bottom.
    @Test
    func endOfTheList() async throws {
        try await draw("list-end", in: [.light, .small, .largestText], scrollsToEnd: true) { library in
            PurchaseList(library: library, hasNoPasscode: false)
        }
    }

    @Test
    func listOfOneArea() async throws {
        try await draw("list-area") { library in
            PurchaseList(library: library, hasNoPasscode: false, areaID: library.areas[1].id)
        }
    }

    @Test
    func listOfAnEmptyArea() async throws {
        try await draw("list-area-empty") { library in
            PurchaseList(library: library, hasNoPasscode: false, areaID: library.areas[3].id)
        }
    }

    @Test
    func listWhileSearching() async throws {
        try await draw("list-search") { library in
            PurchaseList(library: library, hasNoPasscode: false, search: "Exemplo")
        }
    }

    @Test
    func listWithoutAResult() async throws {
        try await draw("list-no-result") { library in
            PurchaseList(library: library, hasNoPasscode: false, search: "Piano")
        }
    }

    @Test
    func listWithNothingEndingSoon() async throws {
        try await draw("list-calm") { library in
            PurchaseList(library: keeping([1, 2, 3, 4, 5], of: library), hasNoPasscode: false)
        }
    }

    @Test
    func listWithNothingCovered() async throws {
        try await draw("list-nothing-covered") { library in
            PurchaseList(library: keeping([4, 5], of: library), hasNoPasscode: true)
        }
    }

    @Test
    func listOfOnePurchase() async throws {
        try await draw("list-one", in: [.light, .dark]) { library in
            PurchaseList(library: keeping([3], of: library), hasNoPasscode: false)
        }
    }

    @Test
    func listWithTheLongestTexts() async throws {
        try await draw("list-long") { library in
            PurchaseList(library: adding(longPurchase(), to: library), hasNoPasscode: false)
        }
    }

    @Test
    func listOfManyPurchases() async throws {
        let library = TestSupport.newLibrary()
        for number in 1...250 {
            var purchase = TestSupport.purchase("Purchase \(number)", on: "2024-01-01")
            purchase.warranty = .until(SampleData.today.adding(days: number * 5 - 200))
            try library.save(purchase)
        }
        try await draw("list-many", in: [.light], scrollsToEnd: true) { _ in
            PurchaseList(library: library, hasNoPasscode: false)
        }
    }

    @Test
    func emptyList() async throws {
        try await draw("empty", in: Look.all + [.landscape]) { _ in
            PurchaseList(library: TestSupport.newLibrary(), hasNoPasscode: false)
        }
    }

    @Test
    func emptyListWithoutAPasscode() async throws {
        try await draw("empty-no-passcode", in: Look.usual + [.largestText]) { _ in
            PurchaseList(library: TestSupport.newLibrary(), hasNoPasscode: true)
        }
    }

    // MARK: - One purchase

    @Test
    func detailOfAWarrantyThatEndsSoon() async throws {
        try await draw("detail-ending", in: Look.all + [.landscape]) { library in detail(0, of: library) }
    }

    @Test
    func detailOfACoveredPurchase() async throws {
        try await draw("detail-covered") { library in detail(2, of: library) }
    }

    @Test
    func detailOfAnExpiredPurchase() async throws {
        try await draw("detail-expired") { library in detail(5, of: library) }
    }

    @Test
    func detailWithoutAWarranty() async throws {
        try await draw("detail-no-warranty") { library in detail(4, of: library) }
    }

    @Test
    func detailOnTheLastDay() async throws {
        try await draw("detail-last-day") { library in
            detail(6, of: adding(lastDayPurchase(), to: library))
        }
    }

    /// Everything a purchase can have, from top to bottom.
    @Test
    func wholeDetail() async throws {
        let size = CGRect(x: 0, y: 0, width: 402, height: 1_500)
        try await draw("detail-whole", in: [.light, .dark, .portuguese], frame: size) { library in
            detail(6, of: adding(longPurchase(), to: library, photos: 3))
        }
    }

    @Test
    func endOfTheDetail() async throws {
        try await draw("detail-end", in: [.light, .small, .largestText], scrollsToEnd: true) { library in
            detail(6, of: adding(longPurchase(), to: library, photos: 3))
        }
    }

    // MARK: - The form

    @Test
    func newForm() async throws {
        try await draw("form-new", in: Look.all) { library in
            PurchaseForm(
                library: library, draft: PurchaseDraft(library: library, areaID: nil), ways: CaptureWay.allCases
            )
        }
    }

    /// As on a device without a camera, such as the Simulator.
    @Test
    func newFormWithPhotosOnly() async throws {
        try await draw("form-new-photos-only", in: [.light]) { library in
            PurchaseForm(library: library, draft: PurchaseDraft(library: library, areaID: nil), ways: [.photos])
        }
    }

    @Test
    func form() async throws {
        try await draw("form") { library in
            PurchaseForm(
                library: library, draft: PurchaseDraft(library: library, editing: library.purchases[0]),
                ways: CaptureWay.allCases
            )
        }
    }

    /// The form from top to bottom, with an invoice's code read and a price that is not one.
    @Test
    func wholeForm() async throws {
        let size = CGRect(x: 0, y: 0, width: 402, height: 1_500)
        let code = try #require(FiscalCode(payload: TestSupport.invoicePayload))
        try await draw("form-whole", in: [.light, .dark, .portuguese], frame: size) { library in
            PurchaseForm(library: library, draft: filledDraft(in: library, with: code), ways: CaptureWay.allCases)
        }
        try await draw("form-whole", in: [.largestText], frame: Self.tall) { library in
            PurchaseForm(library: library, draft: filledDraft(in: library, with: code), ways: CaptureWay.allCases)
        }
    }

    @Test
    func endOfTheForm() async throws {
        try await draw("form-end", in: [.light, .small, .largestText], scrollsToEnd: true) { library in
            PurchaseForm(
                library: library, draft: PurchaseDraft(library: library, editing: library.purchases[0]),
                ways: CaptureWay.allCases
            )
        }
    }

    // MARK: - Settings

    @Test
    func settingsScreen() async throws {
        try await draw("settings", in: Look.all) { library in SettingsView(library: library) }
        try await draw("settings-whole", in: [.largestText], frame: Self.tall) { library in
            SettingsView(library: library)
        }
    }

    @Test
    func areas() async throws {
        try await draw("areas") { library in NavigationStack { AreasView(library: library) } }
    }

    @Test
    func areaForm() async throws {
        try await draw("area-form") { library in AreaForm(library: library, area: library.areas[1]) }
    }

    @Test
    func backup() async throws {
        try await draw("backup", in: Look.all) { library in
            NavigationStack { BackupView(model: backupModel(of: library)) }
        }
    }

    /// The code on its slip, once the user has asked for it and saved it.
    @Test
    func backupWithTheCode() async throws {
        settings.set(SampleData.today.date(), forKey: SettingsKey.lastBackup)
        try await draw("backup-code", in: Look.all) { library in
            NavigationStack { BackupView(model: readyBackupModel(of: library), isCodeShown: true) }
        }
        try await draw("backup-whole", in: [.largestText], frame: Self.tall) { library in
            NavigationStack { BackupView(model: readyBackupModel(of: library), isCodeShown: true) }
        }
    }

    @Test
    func restoreCode() async throws {
        try await draw("restore-code") { library in RestoreCodeForm(model: backupModel(of: library)) }
    }

    @Test
    func wrongRestoreCode() async throws {
        let model = backupModel(of: TestSupport.newLibrary())
        await model.open(typedCode: "wrong")
        try await draw("restore-code-wrong", in: [.light, .dark]) { _ in RestoreCodeForm(model: model) }
    }

    // MARK: - Photos, the lock and failures

    @Test
    func photo() async throws {
        try await draw("photo") { library in
            PhotoViewer(url: library.files.photoURL(library.contents.photoIDs[0]), title: library.purchases[0].name)
        }
    }

    @Test
    func missingPhoto() async throws {
        try await draw("photo-missing") { library in
            PhotoViewer(url: library.files.photoURL(UUID()), title: library.purchases[0].name)
        }
    }

    @Test
    func locked() async throws {
        try await draw("locked", in: Look.all + [.landscape]) { _ in
            ShieldView(lock: AppLock(ownerCheck: SystemOwnerCheck()))
        }
    }

    @Test
    func failure() async throws {
        try await draw("failure", in: Look.all) { library in
            LibraryFailureView(library: library, failure: .unreadable)
        }
    }

    @Test
    func failureOfANewerVersion() async throws {
        try await draw("failure-newer", in: [.light, .dark]) { library in
            LibraryFailureView(library: library, failure: .newerVersion)
        }
    }

    // MARK: - What the screens show

    private func detail(_ index: Int, of library: Library) -> some View {
        NavigationStack {
            PurchaseDetail(library: library, purchaseID: library.purchases[index].id, today: SampleData.today)
        }
    }

    /// The library with only some of its purchases left, by their place in the sample.
    private func keeping(_ kept: [Int], of library: Library) -> Library {
        for (index, purchase) in library.purchases.enumerated() where !kept.contains(index) {
            do {
                try library.delete(purchase.id)
            } catch {
                Issue.record(error)
            }
        }
        return library
    }

    private func adding(_ purchase: Purchase, to library: Library, photos: Int = 0) -> Library {
        do {
            let photo = SampleData.receiptPhoto(for: purchase)
            try library.save(purchase, adding: Array(repeating: photo, count: photos))
        } catch {
            Issue.record(error)
        }
        return library
    }

    /// A purchase with every detail filled in and texts as long as people write them.
    private func longPurchase() -> Purchase {
        var purchase = Purchase(
            name: "Combined fridge and freezer with ice maker, stainless steel, left-hand door",
            purchasedOn: SampleData.today.adding(months: -36).adding(days: 2)
        )
        purchase.shop = "Eletrodomésticos e Companhia do Bairro Novo, Lda."
        purchase.price = 12_499.99
        purchase.deliveredOn = SampleData.today.adding(months: -36).adding(days: 9)
        purchase.serialNumber = "SN-0123-4567-89AB-CDEF-0123"
        purchase.documentNumber = "FR 2026A15/000123456"
        purchase.atcud = "ABCD1234-123456"
        purchase.notes = "The door was changed on delivery. The shop keeps the old one until the end of the month."
        purchase.areaID = SampleData.areas(inPortuguese: false)[1].id
        return purchase
    }

    private func lastDayPurchase() -> Purchase {
        var purchase = Purchase(name: "Desk lamp", purchasedOn: SampleData.today.adding(months: -24))
        purchase.warranty = .until(SampleData.today)
        return purchase
    }

    private func filledDraft(in library: Library, with code: FiscalCode) -> PurchaseDraft {
        let draft = PurchaseDraft(library: library, areaID: library.areas[1].id)
        draft.apply(code)
        draft.priceText = "24.2.0"
        draft.arrivedLater = true
        return draft
    }

    private func backupModel(of library: Library) -> BackupModel {
        BackupModel(library: library, codes: codes, settings: settings, workFolder: TestSupport.newFolder())
    }

    private func readyBackupModel(of library: Library) -> BackupModel {
        let model = backupModel(of: library)
        model.prepare()
        model.hasSavedCode = true
        return model
    }

    // MARK: - Drawing

    /// Draws a screen in some looks and saves the pictures.
    ///
    /// - Parameters:
    ///   - name: The first part of each picture's name; the look is the second.
    ///   - looks: How it is drawn.
    ///   - frame: The size of the window, when it is not the one of the look.
    ///   - scrollsToEnd: Whether to scroll to the end; the screen then has to be one that scrolls.
    ///   - screen: Makes the screen from a new library, in the language of the look.
    private func draw(
        _ name: String,
        in looks: [Look] = Look.usual,
        frame: CGRect? = nil,
        scrollsToEnd: Bool = false,
        @ViewBuilder screen: (Library) -> some View
    ) async throws {
        try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        for look in looks {
            let locale = Locale(identifier: look == .portuguese ? "pt-PT" : "en-GB")
            let library = Library.sample(inPortuguese: look == .portuguese)
            let window = UIWindow(windowScene: scene)
            if let frame = frame ?? look.frame {
                window.frame = frame
            }
            switch look {
            case .largeText:
                window.traitOverrides.preferredContentSizeCategory = .accessibilityLarge
            case .largestText:
                window.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge
            case .landscape:
                window.traitOverrides.verticalSizeClass = .compact
            case .light, .dark, .small, .portuguese:
                break
            }
            window.overrideUserInterfaceStyle = look == .dark ? .dark : .light
            window.rootViewController = UIHostingController(
                rootView: screen(library).defaultAppStorage(settings).environment(\.locale, locale)
            )
            window.makeKeyAndVisible()
            defer {
                window.rootViewController = nil
                window.isHidden = true
            }

            // The photos and the bars need a moment.
            try await Task.sleep(for: .milliseconds(Self.isWarm ? 1_000 : 4_000))
            Self.isWarm = true
            if scrollsToEnd {
                try await scrollToEnd(of: window)
            }

            // The result is checked because a blank picture can still be large enough.
            var isDrawn = false
            let picture = UIGraphicsImageRenderer(bounds: window.bounds).pngData { _ in
                isDrawn = window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
            }
            #expect(isDrawn)
            #expect(picture.count > 10_000)
            try picture.write(to: Self.folder.appending(path: "\(name)-\(look.rawValue).png"))
        }
    }

    private func scrollToEnd(of window: UIWindow) async throws {
        let page = try #require(scrollView(in: window))
        // More than once: a list knows its full height only after its last rows have been made.
        for _ in 0..<4 {
            let end = page.contentSize.height + page.adjustedContentInset.bottom - page.bounds.height
            // At rest the page sits below the bar, at minus the top inset, not at zero.
            #expect(end > -page.adjustedContentInset.top)
            page.setContentOffset(CGPoint(x: 0, y: end), animated: false)
            try await Task.sleep(for: .milliseconds(250))
        }
    }

    /// The first view that scrolls, in a view and those inside it.
    private func scrollView(in view: UIView) -> UIScrollView? {
        if let view = view as? UIScrollView {
            return view
        }
        return view.subviews.lazy.compactMap { self.scrollView(in: $0) }.first
    }
}
