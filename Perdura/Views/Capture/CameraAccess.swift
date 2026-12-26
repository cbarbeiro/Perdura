import AVFoundation

/// Whether the user lets the app use the camera.
enum CameraAccess {
    /// Checks the user's choice, asking the first time.
    static func isAllowed() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: true
        case .notDetermined: await AVCaptureDevice.requestAccess(for: .video)
        default: false
        }
    }
}
