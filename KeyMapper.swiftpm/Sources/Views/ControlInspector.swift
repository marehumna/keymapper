import Foundation
import SwiftUI

struct ControlInspector: View {
    @Binding var profile: Profile
    @Binding var selectedID: Control.ID?

    private var index: Int? {
        profile.controls.firstIndex { $0.id == selectedID }
    }

    var body: some View {
        Group {
            if let index {
                Form {
                    Section("Control") {
                        TextField("Name", text: $profile.controls[index].name)
                        Picker("Type", selection: $profile.controls[index].kind) {
                            ForEach(ControlKind.allCases) { kind in
                                Text(kind.title).tag(kind)
                            }
                        }
                        Text(profile.controls[index].kind.summary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    bindingSection(index: index)
                    geometrySection(index: index)

                    Section {
                        Button {
                            duplicate(index: index)
                        } label: {
                            Label("Duplicate Control", systemImage: "plus.square.on.square")
                        }
                        Button(role: .destructive) {
                            delete(index: index)
                        } label: {
                            Label("Delete Control", systemImage: "trash")
                        }
                    }
                }
            } else {
                ContentUnavailableView(
                    "Select a control",
                    systemImage: "hand.tap",
                    description: Text("Tap a marker on the canvas to edit it.")
                )
            }
        }
    }

    // MARK: - Binding

    @ViewBuilder
    private func bindingSection(index: Int) -> some View {
        Section("Binding") {
            switch profile.controls[index].kind {
            case .tap, .hold:
                KeyField(title: "Key", key: $profile.controls[index].key)
                Stepper(value: $profile.controls[index].durationMS, in: 8...5000, step: 8) {
                    LabeledContent("Duration", value: "\(profile.controls[index].durationMS) ms")
                }

            case .joystick:
                KeyField(title: "Up", key: $profile.controls[index].joystickKeys.up)
                KeyField(title: "Left", key: $profile.controls[index].joystickKeys.left)
                KeyField(title: "Down", key: $profile.controls[index].joystickKeys.down)
                KeyField(title: "Right", key: $profile.controls[index].joystickKeys.right)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Deadzone")
                        Spacer()
                        Text(String(format: "%.2f", profile.controls[index].deadzone))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $profile.controls[index].deadzone, in: 0...0.4)
                }

            case .look:
                KeyField(title: "Activation", key: $profile.controls[index].activationKey)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Sensitivity")
                        Spacer()
                        Text(String(format: "%.2f×", profile.controls[index].sensitivity))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $profile.controls[index].sensitivity, in: 0.1...5)
                }
                Toggle("Invert Y", isOn: $profile.controls[index].invertY)

            case .macro:
                KeyField(title: "Trigger", key: $profile.controls[index].key)
                LabeledContent("Steps", value: "\(profile.controls[index].macroSteps.count)")
                Text("Edit the sequence in the Macros tab.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Geometry

    @ViewBuilder
    private func geometrySection(index: Int) -> some View {
        Section("Geometry") {
            sliderRow("X", value: $profile.controls[index].point.x)
            sliderRow("Y", value: $profile.controls[index].point.y)

            if profile.controls[index].kind == .joystick {
                sliderRow(
                    "Diameter",
                    value: Binding(
                        get: { profile.controls[index].size.width },
                        set: { newValue in
                            profile.controls[index].size = NormalizedSize(
                                width: newValue,
                                height: newValue
                            )
                        }
                    ),
                    range: 0.04...0.9
                )
            } else if profile.controls[index].kind == .look {
                sliderRow("Width", value: $profile.controls[index].size.width, range: 0.04...0.9)
                sliderRow("Height", value: $profile.controls[index].size.height, range: 0.04...0.9)
            }
        }
    }

    private func sliderRow(
        _ title: String,
        value: Binding<Double>,
        range: ClosedRange<Double> = 0...1
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(String(format: "%.3f", value.wrappedValue))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: range)
        }
    }

    // MARK: - Actions

    private func duplicate(index: Int) {
        var copy = profile.controls[index]
        copy.id = UUID()
        copy.name = "\(copy.name) Copy"
        for stepIndex in copy.macroSteps.indices {
            copy.macroSteps[stepIndex].id = UUID()
        }
        profile.controls.append(copy)
        selectedID = copy.id
    }

    private func delete(index: Int) {
        profile.controls.remove(at: index)
        selectedID = nil
    }
}
