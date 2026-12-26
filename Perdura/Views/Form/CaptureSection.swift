import PhotosUI
import SwiftUI
import VisionKit

/// The quick ways to fill in the form: the invoice's code, the camera and the photo library.
struct CaptureSection: View {
    let draft: PurchaseDraft

    @Environment(\.openURL) private var openURL

    @State private var camera: CameraUse?
    @State private var isExplainingAccess = false
    @State private var isPickingPhotos = false
    @State private var picked: [PhotosPickerItem] = []

    var body: some View {
        Section {
            if DataScannerViewController.isSupported {
                Button("Scan the invoice's QR code", systemImage: "qrcode.viewfinder", action: scanCode)
            }
            if VNDocumentCameraViewController.isSupported {
                Button("Photograph the receipt", systemImage: "camera", action: photograph)
            }
            // This button is always there, so it carries what the others open too.
            Button("Choose from Photos", systemImage: "photo.on.rectangle", action: choosePhotos)
                .photosPicker(
                    isPresented: $isPickingPhotos,
                    selection: $picked,
                    maxSelectionCount: max(1, PurchaseDraft.maximumPhotos - draft.photoCount),
                    matching: .images
                )
                .onChange(of: picked) {
                    addPicked()
                }
                .fullScreenCover(item: $camera) { use in
                    switch use {
                    case .code:
                        CodeScannerScreen(found: draft.apply)
                    case .document:
                        DocumentCamera(finished: addPages, failed: showCameraProblem)
                            .ignoresSafeArea()
                    }
                }
                .alert("Perdura may not use the camera", isPresented: $isExplainingAccess) {
                    Button("Open Settings", action: openSettings)
                    Button("Not now", role: .cancel) {}
                } message: {
                    Text("Allow the camera in Settings, or choose a photo you already have.")
                }
            if draft.hasReadCode {
                Label("Invoice code read. Check the details below.", systemImage: "checkmark.circle")
                    .foregroundStyle(.secondary)
            }
            if draft.isWorking {
                ProgressView("Preparing the photos")
            }
            if draft.photoCount > 0 {
                FormPhotos(draft: draft)
            }
        } header: {
            Text("Receipt")
        } footer: {
            if draft.photoCount == 0 {
                Text("Add a photo of the whole receipt: the shop can ask for it, and printed ones fade.")
            }
        }
        .labelStyle(.row)
        .disabled(draft.isWorking)
    }

    private func scanCode() {
        Task { await open(.code) }
    }

    private func photograph() {
        Task { await open(.document) }
    }

    private func open(_ use: CameraUse) async {
        if await CameraAccess.isAllowed() {
            camera = use
        } else {
            isExplainingAccess = true
        }
    }

    private func choosePhotos() {
        isPickingPhotos = true
    }

    /// Reads the pictures picked in Photos. Emptying the selection lets the same one be picked again.
    private func addPicked() {
        guard !picked.isEmpty else { return }
        let items = picked
        picked = []
        Task {
            await draft.add(
                items.map { item in
                    {
                        guard let data = try await item.loadTransferable(type: Data.self) else {
                            throw ReceiptImage.Problem.notAnImage
                        }
                        return data
                    }
                }
            )
        }
    }

    private func addPages(_ pages: [Data]) {
        Task { await draft.add(pages) }
    }

    private func showCameraProblem() {
        draft.problem = "The camera stopped. Try again."
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}
