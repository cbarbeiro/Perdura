import SwiftUI

/// The app's entry point.
@main
struct PerduraApp: App {
    @UIApplicationDelegateAdaptor private var appDelegate: AppDelegate
    @State private var library = Self.startingLibrary()

    var body: some Scene {
        WindowGroup {
            RootView(library: library, lock: .shared)
        }
    }

    /// The user's library, or made-up purchases for the screen tests.
    private static func startingLibrary() -> Library {
        #if DEBUG
        if RunContext.isUnderScreenTest { return .sample() }
        #endif
        return Library(files: .live)
    }
}
