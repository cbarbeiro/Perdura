import SwiftUI
import VisionKit

/// iOS's own live scanner, reading QR codes only.
struct CodeScanner: UIViewControllerRepresentable {
    /// Called with the text of each code that comes into view.
    let read: (String) -> Void
    /// Called when the camera cannot be used.
    let failed: () -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        // An invoice's code is dense, so detail matters more than speed.
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.qr])],
            qualityLevel: .accurate,
            recognizesMultipleItems: true,
            isHighFrameRateTrackingEnabled: false,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        do {
            try scanner.startScanning()
        } catch {
            // The view is still being made: tell it a moment later.
            Task { failed() }
        }
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
        context.coordinator.scanner = self
    }

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.stopScanning()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: DataScannerViewControllerDelegate {
        var scanner: CodeScanner

        init(_ scanner: CodeScanner) {
            self.scanner = scanner
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]
        ) {
            for case .barcode(let code) in addedItems {
                if let payload = code.payloadStringValue {
                    scanner.read(payload)
                }
            }
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController,
            becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable
        ) {
            scanner.failed()
        }
    }
}
