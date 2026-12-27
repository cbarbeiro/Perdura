import Foundation

/// How the app was started.
///
/// Both answers turn the lock off, so they exist only in debug builds for the Simulator: on an
/// iPhone, and in a released app, they are always no.
enum RunContext {
    /// What the screen tests start the app with. They use the same words in `MainFlowTests`.
    private static let screenTestArgument = "-screen-tests"

    /// Whether tests started the app. The real library must not be open for them, nor the lock's
    /// window in front.
    static var isUnderTest: Bool {
        #if DEBUG && targetEnvironment(simulator)
        // The unit tests load themselves into the app.
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
            || NSClassFromString("XCTestCase") != nil
            || isUnderScreenTest
        #else
        false
        #endif
    }

    /// Whether the screen tests started the app. They tap through it from outside, so it shows them
    /// made-up purchases, and the recovery code without asking for the owner.
    static var isUnderScreenTest: Bool {
        #if DEBUG && targetEnvironment(simulator)
        ProcessInfo.processInfo.arguments.contains(screenTestArgument)
        #else
        false
        #endif
    }
}
