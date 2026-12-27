import SwiftUI

/// Reminders, areas, backup and what the app does with the user's data.
struct SettingsView: View {
    let library: Library

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage(SettingsKey.reminders) private var areRemindersOn = true
    @State private var areNoticesBlocked = false

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        Toggle("Remind me before a warranty ends", isOn: $areRemindersOn)
                            .tint(Theme.buttonFill)
                        if areRemindersOn, areNoticesBlocked {
                            Label("The iPhone is not letting Perdura show notifications.", systemImage: "bell.slash")
                                .labelStyle(.row)
                            Button("Open Settings", action: openSettings)
                        }
                    } footer: {
                        Text("30 days and 7 days before the end, without saying what you bought.")
                            .foregroundStyle(.quiet)
                    }
                    Section {
                        NavigationLink {
                            AreasView(library: library)
                        } label: {
                            Label("Areas", systemImage: "square.grid.2x2")
                        }
                        NavigationLink {
                            BackupView(library: library)
                        } label: {
                            Label("Backup", systemImage: "lock.doc")
                        }
                    }
                    .labelStyle(.row)
                    Section("Privacy") {
                        Text("Perdura has no account and never uses the internet. Your receipts stay on this iPhone, and in its own backup if you have one.")
                        Text("A photo shows everything printed on the receipt, such as your tax number. Remember that before you share one.")
                        LabeledContent("Version") {
                            Text(version)
                                .foregroundStyle(.quiet)
                        }
                    }
                }
                .listRowBackground(Color.surface)
            }
            .paperForm()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark", action: close)
                        .tint(Theme.buttonFill)
                }
            }
        }
        // Checked again on return from the iPhone's Settings, where the answer can change.
        .task(id: scenePhase) {
            areNoticesBlocked = await ReminderScheduler.isBlocked()
        }
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    private func close() {
        dismiss()
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openNotificationSettingsURLString) else { return }
        openURL(url)
    }
}

#if DEBUG
#Preview {
    SettingsView(library: .sample())
}
#endif
