import PhotosUI
import SwiftUI

/// The quick ways to fill in the form: the invoice's code, the camera and the photo library.
struct CaptureSection: View {
    let draft: PurchaseDraft
    let ways: [CaptureWay]

    @Environment(\.openURL) private var openURL

    @State private var camera: CameraUse?
    @State private var isExplainingAccess = false
    @State private var isPickingPhotos = false
    @State private var picked: [PhotosPickerItem] = []

    var body: some View {
        Section {
            CaptureButtons(ways: ways, start: start)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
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
            if hasNews {
                VStack(alignment: .leading, spacing: Theme.spacing) {
                    if draft.hasReadCode {
                        Label {
                            Text("Invoice code read. Check the details below.")
                        } icon: {
                            Image(systemName: "checkmark.circle")
                                .foregroundStyle(.tint)
                        }
                        .labelStyle(.compact)
                    }
                    if draft.isWorking {
                        ProgressView("Preparing the photos")
                    }
                    if draft.photoCount > 0 {
                        FormPhotos(draft: draft)
                    }
                }
                // In line with the texts of the form, and clear of the section's rounded corner.
                .listRowInsets(EdgeInsets(top: Theme.spacing, leading: Theme.formInset, bottom: 0, trailing: 0))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
        } header: {
            Text("Receipt")
        } footer: {
            if draft.photoCount == 0 {
                Text("Add a photo of the whole receipt: the shop can ask for it, and printed ones fade.")
                    .foregroundStyle(.quiet)
            }
        }
        .disabled(draft.isWorking)
    }

    /// Whether there is anything to show under the buttons.
    private var hasNews: Bool {
        draft.hasReadCode || draft.isWorking || draft.photoCount > 0
    }

    private func start(_ way: CaptureWay) {
        switch way {
        case .code: Task { await open(.code) }
        case .camera: Task { await open(.document) }
        case .photos: isPickingPhotos = true
        }
    }

    private func open(_ use: CameraUse) async {
        if await CameraAccess.isAllowed() {
            camera = use
        } else {
            isExplainingAccess = true
        }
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
