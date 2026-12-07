import Foundation
import SwiftUI

struct MacrosView: View {
    @EnvironmentObject private var store: ProfileStore

    private var profile: Profile { store.activeProfile }
    private var macros: [Control] { profile.controls.filter { $0.kind == .macro } }

    var body: some View {
        List {
            if macros.isEmpty {
                Section {
                    ContentUnavailableView {
                        Label("No macros", systemImage: "bolt.slash")
                    } description: {
                        Text("Add a macro to fire a timed sequence of taps and holds.")
                    } actions: {
                        Button("Add Macro") {
                            addMacro()
                        }
                    }
                }
            }

            ForEach(macros) { macro in
                if let index = index(of: macro) {
                    macroSection(index: index)
                }
            }
        }
        .navigationTitle("Macros")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                EditButton()
                    .disabled(macros.isEmpty)
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    addMacro()
                } label: {
                    Label("New Macro", systemImage: "plus")
                }
            }
        }
    }

    @ViewBuilder
    private func macroSection(index: Int) -> some View {
        Section {
            TextField("Name", text: binding(for: \.name, at: index))
            KeyField(title: "Trigger", key: binding(for: \.key, at: index))

            ForEach(profile.controls[index].macroSteps) { step in
                if let stepIndex = profile.controls[index].macroSteps.firstIndex(where: { $0.id == step.id }) {
                    MacroStepRow(step: stepBinding(control: index, step: stepIndex))
                        .swipeActions {
                            Button(role: .destructive) {
                                removeStep(control: index, step: step.id)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            }
            .onMove { source, destination in
                moveSteps(control: index, from: source, to: destination)
            }

            Menu {
                Button {
                    addStep(.tap, to: index)
                } label: {
                    Label("Tap", systemImage: "hand.tap")
                }
                Button {
                    addStep(.hold, to: index)
                } label: {
                    Label("Hold", systemImage: "hand.point.up.left")
                }
                Button {
                    addStep(.delay, to: index)
                } label: {
                    Label("Delay", systemImage: "clock")
                }
            } label: {
                Label("Add Step", systemImage: "plus")
            }
        } header: {
            HStack {
                Text(profile.controls[index].name.isEmpty ? "Macro" : profile.controls[index].name)
                Spacer()
                Text("\(profile.controls[index].macroSteps.count) steps")
                    .foregroundStyle(.secondary)
            }
        } footer: {
            Button(role: .destructive) {
                deleteMacro(index: index)
            } label: {
                Label("Delete Macro", systemImage: "trash")
            }
        }
    }

    // MARK: - Bindings

    private func binding<T>(
        for keyPath: WritableKeyPath<Control, T>,
        at index: Int
    ) -> Binding<T> {
        Binding(
            get: {
                guard store.activeProfile.controls.indices.contains(index) else {
                    return Control(kind: .macro, name: "Macro", point: .center)[keyPath: keyPath]
                }
                return store.activeProfile.controls[index][keyPath: keyPath]
            },
            set: { newValue in
                var profile = store.activeProfile
                guard profile.controls.indices.contains(index) else { return }
                profile.controls[index][keyPath: keyPath] = newValue
                store.activeProfile = profile
            }
        )
    }

    private func stepBinding(control index: Int, step stepIndex: Int) -> Binding<MacroStep> {
        Binding(
            get: {
                guard store.activeProfile.controls.indices.contains(index),
                      store.activeProfile.controls[index].macroSteps.indices.contains(stepIndex) else {
                    return MacroStep(kind: .tap)
                }
                return store.activeProfile.controls[index].macroSteps[stepIndex]
            },
            set: { newValue in
                var profile = store.activeProfile
                guard profile.controls.indices.contains(index),
                      profile.controls[index].macroSteps.indices.contains(stepIndex) else {
                    return
                }
                profile.controls[index].macroSteps[stepIndex] = newValue
                store.activeProfile = profile
            }
        )
    }

    // MARK: - Helpers

    private func index(of macro: Control) -> Int? {
        profile.controls.firstIndex { $0.id == macro.id }
    }

    private func addMacro() {
        var profile = store.activeProfile
        let control = Control(
            kind: .macro,
            name: "Macro",
            point: .center,
            key: "",
            macroSteps: [MacroStep(kind: .tap, point: .center, durationMS: 40)]
        )
        profile.controls.append(control)
        store.activeProfile = profile
        Haptics.tap(enabled: store.settings.haptics)
    }

    private func deleteMacro(index: Int) {
        var profile = store.activeProfile
        guard profile.controls.indices.contains(index) else { return }
        profile.controls.remove(at: index)
        store.activeProfile = profile
    }

    private func addStep(_ kind: MacroStep.Kind, to index: Int) {
        var profile = store.activeProfile
        guard profile.controls.indices.contains(index) else { return }
        var step = MacroStep(kind: kind)
        step.point = profile.controls[index].point
        profile.controls[index].macroSteps.append(step)
        store.activeProfile = profile
        Haptics.tap(enabled: store.settings.haptics)
    }

    private func removeStep(control index: Int, step id: MacroStep.ID) {
        var profile = store.activeProfile
        guard profile.controls.indices.contains(index) else { return }
        profile.controls[index].macroSteps.removeAll { $0.id == id }
        store.activeProfile = profile
    }

    private func moveSteps(control index: Int, from source: IndexSet, to destination: Int) {
        var profile = store.activeProfile
        guard profile.controls.indices.contains(index) else { return }
        profile.controls[index].macroSteps.move(fromOffsets: source, toOffset: destination)
        store.activeProfile = profile
    }
}

struct MacroStepRow: View {
    @Binding var step: MacroStep

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(step.kind.title, systemImage: step.kind.symbol)
                    .font(.subheadline.weight(.medium))
                Spacer()
                Picker("Type", selection: $step.kind) {
                    ForEach(MacroStep.Kind.allCases) { kind in
                        Text(kind.title).tag(kind)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }

            if step.kind == .delay {
                Stepper(value: $step.delayMS, in: 0...60000, step: 10) {
                    LabeledContent("Delay", value: "\(step.delayMS) ms")
                }
            } else {
                Stepper(value: $step.durationMS, in: 8...5000, step: 8) {
                    LabeledContent("Duration", value: "\(step.durationMS) ms")
                }
                VStack(spacing: 6) {
                    sliderRow("X", value: $step.point.x)
                    sliderRow("Y", value: $step.point.y)
                }
            }
        }
        .padding(.vertical, 2)
    }

    private func sliderRow(_ title: String, value: Binding<Double>) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.caption)
                .frame(width: 14, alignment: .leading)
            Slider(value: value, in: 0...1)
            Text(String(format: "%.2f", value.wrappedValue))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 38, alignment: .trailing)
        }
    }
}
