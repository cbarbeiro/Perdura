import SwiftUI
import VisionKit

/// The ways to fill in the form without typing, the quickest first.
enum CaptureWay: CaseIterable, Identifiable {
    case code
    case camera
    case photos

    var id: Self { self }

    /// The ones this device has. A photo from the library is always possible.
    @MainActor static var available: [CaptureWay] {
        allCases.filter { way in
            switch way {
            case .code: DataScannerViewController.isSupported
            case .camera: VNDocumentCameraViewController.isSupported
            case .photos: true
            }
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .code: "Scan the invoice's QR code"
        case .camera: "Photograph the receipt"
        case .photos: "Choose from Photos"
        }
    }

    var symbol: String {
        switch self {
        case .code: "qrcode.viewfinder"
        case .camera: "camera"
        case .photos: "photo.on.rectangle"
        }
    }
}
