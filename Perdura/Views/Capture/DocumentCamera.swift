import SwiftUI
import VisionKit

/// iOS's own document camera: it finds the paper's edges and straightens the picture.
struct DocumentCamera: UIViewControllerRepresentable {
    /// Called with the pages the user kept.
    let finished: ([Data]) -> Void
    let failed: () -> Void

    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let camera = VNDocumentCameraViewController()
        camera.delegate = context.coordinator
        return camera
    }

    func updateUIViewController(_ camera: VNDocumentCameraViewController, context: Context) {
        context.coordinator.camera = self
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    @MainActor
    final class Coordinator: NSObject, @MainActor VNDocumentCameraViewControllerDelegate {
        var camera: DocumentCamera

        init(_ camera: DocumentCamera) {
            self.camera = camera
        }

        func documentCameraViewController(
            _ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan
        ) {
            // One page over the limit, and an empty one for a page that fails, so that the form says so.
            let count = min(scan.pageCount, PurchaseDraft.maximumPhotos + 1)
            let pages = (0..<count).map { scan.imageOfPage(at: $0).jpegData(compressionQuality: 0.9) ?? Data() }
            camera.dismiss()
            camera.finished(pages)
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            camera.dismiss()
        }

        func documentCameraViewController(
            _ controller: VNDocumentCameraViewController, didFailWithError error: any Error
        ) {
            camera.dismiss()
            camera.failed()
        }
    }
}
