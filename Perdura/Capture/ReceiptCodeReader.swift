import CoreImage
import Foundation
import Vision

/// Looks for an invoice's QR code in a photo of it, on the iPhone itself.
enum ReceiptCodeReader {
    /// The invoice's code, or nothing when the photo shows none.
    @concurrent
    static func fiscalCode(in photo: Data) async -> FiscalCode? {
        guard let picture = try? ReceiptImage.bounded(photo, longestSide: ReceiptImage.longestSideForCode) else {
            return nil
        }
        for payload in await visionPayloads(in: picture) {
            if let code = FiscalCode(payload: payload) { return code }
        }
        // A second reader, for the pictures (and the Simulators) the first one cannot handle.
        for payload in coreImagePayloads(in: picture) {
            if let code = FiscalCode(payload: payload) { return code }
        }
        return nil
    }

    private static func visionPayloads(in picture: CGImage) async -> [String] {
        var request = DetectBarcodesRequest()
        request.symbologies = [.qr]
        guard let found = try? await request.perform(on: picture) else { return [] }
        return found.compactMap(\.payloadString)
    }

    private static func coreImagePayloads(in picture: CGImage) -> [String] {
        guard
            let detector = CIDetector(
                ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
            )
        else { return [] }
        return detector.features(in: CIImage(cgImage: picture)).compactMap { ($0 as? CIQRCodeFeature)?.messageString }
    }
}
