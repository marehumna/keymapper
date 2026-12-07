import SwiftUI

struct KeyRecorderSheet: View {
    @Binding var key: String
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                VStack(spacing: 4) {
                    Text("Press a key")
                        .font(.headline)
                    Text(KeyNames.display(key))
                        .font(.system(size: 42, weight: .bold, design: .monospaced))
                        .foregroundStyle(.tint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                .padding(.top, 8)

                Text("Modifier-only keys are listed below.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], spacing: 8) {
                    ForEach(KeyNames.modifierOptions) { option in
                        Button(option.label) {
                            choose(option.id)
                        }
                        .buttonStyle(.bordered)
                        .font(.caption)
                    }
                }

                Divider()

                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 64), spacing: 8)], spacing: 8) {
                        ForEach(KeyNames.commonKeys, id: \.self) { name in
                            Button(name) {
                                choose(name)
                            }
                            .buttonStyle(.bordered)
                            .font(.caption.monospaced())
                        }
                    }
                    .padding(.bottom, 12)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .contentShape(Rectangle())
            .focusable()
            .focusEffectDisabled()
            .focused($focused)
            .onTapGesture { focused = true }
            .task { focused = true }
            .onKeyPress(phases: [.down]) { press in
                choose(KeyNames.name(for: press))
                return .handled
            }
            .navigationTitle("Record Key")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func choose(_ value: String) {
        key = value
        dismiss()
    }
}

struct KeyField: View {
    let title: String
    @Binding var key: String
    @State private var showingRecorder = false

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
            Spacer(minLength: 12)
            TextField("Key", text: $key)
                .multilineTextAlignment(.trailing)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.system(.body, design: .monospaced))
                .frame(maxWidth: 150)
            Button {
                showingRecorder = true
            } label: {
                Image(systemName: "keyboard")
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Record \(title)")
        }
        .sheet(isPresented: $showingRecorder) {
            KeyRecorderSheet(key: $key)
        }
    }
}
