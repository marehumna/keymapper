import Foundation
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: ProfileStore
    @State private var confirmReset = false
    @State private var confirmDelete = false

    var body: some View {
        Form {
            Section("Editor") {
                Toggle("Show grid", isOn: $store.settings.showGrid)
                Toggle("Snap to grid", isOn: $store.settings.snapToGrid)
                Toggle("Haptics", isOn: $store.settings.haptics)
            }

            Section("Defaults") {
                Stepper(value: $store.settings.defaultTapDuration, in: 8...500, step: 4) {
                    LabeledContent("Tap duration", value: "\(store.settings.defaultTapDuration) ms")
                }
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Look sensitivity")
                        Spacer()
                        Text(String(format: "%.2f×", store.settings.defaultSensitivity))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $store.settings.defaultSensitivity, in: 0.1...5)
                }
            }

            Section("Data") {
                LabeledContent("Profiles", value: "\(store.profiles.count)")
                LabeledContent("Controls in active profile", value: "\(store.activeProfile.controls.count)")
                Button {
                    confirmReset = true
                } label: {
                    Label("Restore sample profile", systemImage: "arrow.counterclockwise")
                }
                Button(role: .destructive) {
                    confirmDelete = true
                } label: {
                    Label("Delete all profiles", systemImage: "trash")
                }
            }

            Section("Storage") {
                LabeledContent("Location", value: store.storageLocation)
                if !store.storagePath.isEmpty {
                    Text(store.storagePath)
                        .font(.caption2.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .truncationMode(.middle)
                }
                if let error = store.lastSaveError {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }

            Section("About") {
                LabeledContent("Version", value: "1.0.0")
                LabeledContent("Profile format", value: "v1 JSON")
                Text("KeyMapper designs touch control layouts and tests key mapping with a wired keyboard. Export a profile as JSON to share it or hand it to a bridge.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Settings")
        .confirmationDialog(
            "Restore the sample profile? This replaces every profile.",
            isPresented: $confirmReset,
            titleVisibility: .visible
        ) {
            Button("Restore Sample", role: .destructive) {
                store.resetToSample()
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog(
            "Delete all profiles?",
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button("Delete All", role: .destructive) {
                store.deleteAll()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}
