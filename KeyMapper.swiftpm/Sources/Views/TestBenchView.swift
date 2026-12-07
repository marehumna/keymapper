import SwiftUI
import UIKit

struct TestBenchView: View {
    @EnvironmentObject private var store: ProfileStore

    @State private var pressed: Set<String> = []
    @State private var log: [LogEntry] = []
    @FocusState private var focused: Bool

    private var profile: Profile { store.activeProfile }

    var body: some View {
        VStack(spacing: 0) {
            statusBar
            Divider()
            GeometryReader { proxy in
                let rect = fittedScreenRect(in: proxy.size)
                ZStack(alignment: .topLeading) {
                    Color(uiColor: .systemGroupedBackground)
                    stage(rect: rect)
                }
            }
            Divider()
            logView
                .frame(height: 130)
        }
        .navigationTitle("Test")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    pressed.removeAll()
                    log.removeAll()
                } label: {
                    Label("Reset", systemImage: "arrow.counterclockwise")
                }
            }
        }
        .focusable()
        .focusEffectDisabled()
        .focused($focused)
        .onTapGesture { focused = true }
        .task { focused = true }
        .onKeyPress(phases: [.down, .up]) { press in
            handle(press)
            return .handled
        }
        .onChange(of: store.activeProfileID) { _, _ in
            pressed.removeAll()
            log.removeAll()
        }
    }

    // MARK: - Status

    private var statusBar: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(focused ? Color.green : Color.orange)
                .frame(width: 8, height: 8)
            Text(focused ? "Keyboard capture active" : "Tap the canvas to capture keys")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            if !pressed.isEmpty {
                Text(pressed.sorted().joined(separator: " + "))
                    .font(.caption.monospaced())
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    // MARK: - Stage

    private func stage(rect: CGRect) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.black)
                .frame(width: rect.width, height: rect.height)

            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(red: 0.05, green: 0.05, blue: 0.07))
                .frame(width: max(rect.width - 10, 1), height: max(rect.height - 10, 1))

            if profile.controls.isEmpty {
                Text("No controls to test")
                    .foregroundStyle(.white.opacity(0.5))
            }

            ForEach(profile.controls) { control in
                TestMarker(
                    control: control,
                    screenSize: rect.size,
                    active: isActive(control),
                    direction: direction(for: control)
                )
                .position(
                    x: CGFloat(control.point.x) * rect.width,
                    y: CGFloat(control.point.y) * rect.height
                )
            }
        }
        .frame(width: rect.width, height: rect.height)
        .position(x: rect.midX, y: rect.midY)
    }

    private func isActive(_ control: Control) -> Bool {
        switch control.kind {
        case .tap, .hold, .macro:
            return isPressed(control.key)
        case .joystick:
            return control.joystickKeys.ordered.contains { isPressed($0) }
        case .look:
            return isPressed(control.activationKey)
        }
    }

    private func isPressed(_ key: String) -> Bool {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        if pressed.contains(trimmed) { return true }
        return pressed.contains { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
    }

    private func direction(for control: Control) -> CGVector {
        guard control.kind == .joystick else { return .zero }

        var dx: CGFloat = 0
        var dy: CGFloat = 0

        if isPressed(control.joystickKeys.left) { dx -= 1 }
        if isPressed(control.joystickKeys.right) { dx += 1 }
        if isPressed(control.joystickKeys.up) { dy -= 1 }
        if isPressed(control.joystickKeys.down) { dy += 1 }

        let length = sqrt(dx * dx + dy * dy)
        guard length > 0 else { return .zero }
        return CGVector(dx: dx / length, dy: dy / length)
    }

    // MARK: - Key handling

    private func handle(_ press: KeyPress) {
        let name = KeyNames.name(for: press)
        switch press.phase {
        case .down:
            if !pressed.contains(name) {
                pressed.insert(name)
                append("↓ \(name)")
            }
        case .up:
            if pressed.remove(name) != nil {
                append("↑ \(name)")
            }
        default:
            break
        }
    }

    private func append(_ text: String) {
        log.insert(LogEntry(text: text), at: 0)
        if log.count > 40 {
            log.removeLast(log.count - 40)
        }
    }

    // MARK: - Layout

    private func fittedScreenRect(in size: CGSize) -> CGRect {
        let aspect: CGFloat = profile.isLandscape ? 4.0 / 3.0 : 3.0 / 4.0
        let padding: CGFloat = 24
        let availableWidth = max(size.width - padding * 2, 1)
        let availableHeight = max(size.height - padding * 2, 1)

        var width = availableWidth
        var height = width / aspect
        if height > availableHeight {
            height = availableHeight
            width = height * aspect
        }

        return CGRect(
            x: (size.width - width) / 2,
            y: (size.height - height) / 2,
            width: width,
            height: height
        )
    }

    // MARK: - Log

    private var logView: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Key log")
                    .font(.caption.weight(.semibold))
                Spacer()
                Text("\(pressed.count) held")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    if log.isEmpty {
                        Text("Press a key to test the active profile.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 16)
                    }
                    ForEach(log) { entry in
                        Text(entry.text)
                            .font(.system(.caption, design: .monospaced))
                            .padding(.horizontal, 16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.bottom, 8)
            }
        }
        .background(Color(uiColor: .secondarySystemGroupedBackground))
    }
}

private struct LogEntry: Identifiable {
    let id = UUID()
    let text: String
}

private struct TestMarker: View {
    let control: Control
    let screenSize: CGSize
    let active: Bool
    let direction: CGVector

    var body: some View {
        Group {
            switch control.kind {
            case .joystick:
                joystick
            case .look:
                look
            case .tap, .hold, .macro:
                pin
            }
        }
        .animation(.easeOut(duration: 0.08), value: active)
    }

    private var pin: some View {
        VStack(spacing: 3) {
            ZStack {
                Circle()
                    .fill(active ? color : color.opacity(0.85))
                    .frame(width: 42, height: 42)
                Image(systemName: control.kind.symbol)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                if active {
                    Circle()
                        .stroke(.white, lineWidth: 2)
                        .frame(width: 52, height: 52)
                }
            }
            Text(control.name)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.black.opacity(0.55), in: Capsule())
            Text(control.triggerLabel)
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.8))
                .padding(.horizontal, 5)
                .padding(.vertical, 1)
                .background(.black.opacity(0.45), in: Capsule())
        }
    }

    private var joystick: some View {
        let diameter = max(screenSize.width * CGFloat(control.size.width), 48)
        let knob = CGSize(
            width: direction.dx * diameter * 0.32,
            height: direction.dy * diameter * 0.32
        )
        return ZStack {
            Circle()
                .fill(color.opacity(active ? 0.28 : 0.14))
                .frame(width: diameter, height: diameter)
            Circle()
                .stroke(color, lineWidth: 2)
                .frame(width: diameter, height: diameter)
            Circle()
                .fill(active ? color : color.opacity(0.7))
                .frame(width: 20, height: 20)
                .offset(knob)
            if active {
                Circle()
                    .fill(.white.opacity(0.9))
                    .frame(width: 10, height: 10)
                    .offset(knob)
            }
        }
    }

    private var look: some View {
        let width = max(screenSize.width * CGFloat(control.size.width), 60)
        let height = max(screenSize.height * CGFloat(control.size.height), 60)
        return ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(color.opacity(active ? 0.22 : 0.08))
                .frame(width: width, height: height)
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(color, style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
                .frame(width: width, height: height)
            VStack(spacing: 4) {
                Image(systemName: "scope")
                    .font(.title3)
                Text(control.name)
                    .font(.caption2.weight(.semibold))
                Text(active ? "ACTIVE" : control.triggerLabel)
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .opacity(0.8)
            }
            .foregroundStyle(color)
            if active {
                Circle()
                    .fill(.white.opacity(0.9))
                    .frame(width: 14, height: 14)
            }
        }
    }

    private var color: Color {
        switch control.kind {
        case .tap: return .blue
        case .hold: return .teal
        case .joystick: return .green
        case .look: return .orange
        case .macro: return .purple
        }
    }
}
