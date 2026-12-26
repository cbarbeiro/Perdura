import SwiftUI
import Testing
import UIKit

@testable import Perdura

/// Draws the app's screens with made-up purchases and saves the pictures, so that the design can be
/// looked at in light, dark, large text and Portuguese without going through the app by hand.
///
/// The pictures go to `.tmp/ios-build/Perdura/screens/` in the Developer-iOS folder.
@MainActor
@Suite(.serialized)
struct ScreenTests {
    /// The ways each screen is drawn.
    private enum Look: String, CaseIterable {
        case light
        case dark
        case largeText = "large-text"
        case portuguese
    }

    private static let folder = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: ".tmp/ios-build/Perdura/screens")

    private let english = Library.sample()
    private let portuguese = Library.sample(inPortuguese: true)

    /// Draws a screen in every look, each with a library in the language of that look.
    private func draw(_ name: String, @ViewBuilder _ screen: (Library) -> some View) async throws {
        try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        for look in Look.allCases {
            let locale = Locale(identifier: look == .portuguese ? "pt-PT" : "en-GB")
            let library = look == .portuguese ? portuguese : english
            let window = UIWindow(windowScene: scene)
            window.rootViewController = UIHostingController(rootView: screen(library).environment(\.locale, locale))
            window.overrideUserInterfaceStyle = look == .dark ? .dark : .light
            if look == .largeText {
                window.traitOverrides.preferredContentSizeCategory = .accessibilityLarge
            }
            window.makeKeyAndVisible()
            // The photos and the navigation bar need a moment.
            try await Task.sleep(for: .milliseconds(900))

            let picture = UIGraphicsImageRenderer(bounds: window.bounds).pngData { _ in
                _ = window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
            }
            window.isHidden = true
            #expect(picture.count > 10_000)
            try picture.write(to: Self.folder.appending(path: "\(name)-\(look.rawValue).png"))
        }
    }

    @Test
    func list() async throws {
        try await draw("list") { library in PurchaseList(library: library, hasNoPasscode: false) }
    }

    @Test
    func emptyList() async throws {
        try await draw("empty") { _ in PurchaseList(library: TestSupport.newLibrary(), hasNoPasscode: true) }
    }

    @Test
    func detail() async throws {
        try await draw("detail") { library in
            NavigationStack {
                PurchaseDetail(library: library, purchaseID: library.purchases[0].id, today: SampleData.today)
            }
        }
    }

    @Test
    func form() async throws {
        try await draw("form") { library in
            PurchaseForm(library: library, draft: PurchaseDraft(library: library, editing: library.purchases[0]))
        }
    }

    @Test
    func newForm() async throws {
        try await draw("form-new") { library in
            PurchaseForm(library: library, draft: PurchaseDraft(library: library, areaID: nil))
        }
    }

    @Test
    func settings() async throws {
        try await draw("settings") { library in SettingsView(library: library) }
    }

    @Test
    func areas() async throws {
        try await draw("areas") { library in NavigationStack { AreasView(library: library) } }
    }

    @Test
    func areaForm() async throws {
        try await draw("area-form") { library in AreaForm(library: library, area: library.areas[0]) }
    }

    @Test
    func backup() async throws {
        try await draw("backup") { library in NavigationStack { BackupView(library: library) } }
    }

    @Test
    func restoreCode() async throws {
        try await draw("restore-code") { library in RestoreCodeForm(model: BackupModel(library: library)) }
    }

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
        try await draw("locked") { _ in ShieldView(lock: AppLock(ownerCheck: SystemOwnerCheck())) }
    }

    @Test
    func failure() async throws {
        try await draw("failure") { library in LibraryFailureView(library: library, failure: .unreadable) }
    }
}
