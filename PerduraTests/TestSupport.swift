import CoreImage.CIFilterBuiltins
import Foundation
import UIKit

@testable import Perdura

/// What several suites need.
enum TestSupport {
    /// A made-up invoice code, in the published form.
    static let invoicePayload =
        "A:501234567*B:123456789*C:PT*D:FR*E:N*F:20260301*G:FR 2026/15*H:ABCD1234-15"
        + "*I1:PT*I7:19.67*I8:4.53*N:4.53*O:24.20*Q:abcd*R:9999"

    /// A folder of its own for one test.
    static func newFolder() -> URL {
        URL.temporaryDirectory.appending(path: "Test-\(UUID().uuidString)")
    }

    static func newFiles() -> LibraryFiles {
        LibraryFiles(directory: newFolder().appending(path: "Receipts"))
    }

    /// An open, empty library in a folder of its own.
    @MainActor
    static func newLibrary() -> Library {
        let library = Library(files: newFiles())
        library.load()
        return library
    }

    static func day(_ stored: String) -> Day {
        Day(stored: stored)!
    }

    static func purchase(_ name: String = "Kettle", on day: String = "2026-03-01") -> Purchase {
        Purchase(name: name, purchasedOn: Self.day(day))
    }

    /// A photo of a sheet of white paper with a QR code on it.
    static func photo(ofCode payload: String) -> Data {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(payload.utf8)
        filter.correctionLevel = "M"
        let code = filter.outputImage!.transformed(by: CGAffineTransform(scaleX: 8, y: 8))
        let picture = UIImage(cgImage: CIContext().createCGImage(code, from: code.extent)!)

        let size = CGSize(width: 1_000, height: 1_400)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.9) { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            picture.draw(at: CGPoint(x: 200, y: 500))
        }
    }

    /// A small plain picture.
    static func plainPhoto(width: Int = 60, height: Int = 90) -> Data {
        let size = CGSize(width: width, height: height)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.9) { context in
            UIColor.systemTeal.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
    }
}
