import SwiftUI

struct ControlMarker: View {
    let control: Control
    let screenSize: CGSize
    let isSelected: Bool

    var body: some View {
        Group {
            switch control.kind {
            case .tap, .hold, .macro:
                pin
            case .joystick:
                joystick
            case .look:
                lookZone
            }
        }
        .overlay {
            if isSelected {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.accentColor, lineWidth: 2)
                    .padding(-5)
            }
        }
    }

    private var pin: some View {
        VStack(spacing: 3) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.92))
                    .frame(width: 42, height: 42)
                Image(systemName: control.kind.symbol)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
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
        return ZStack {
            Circle()
                .fill(color.opacity(0.15))
                .frame(width: diameter, height: diameter)
            Circle()
                .stroke(color, lineWidth: 2)
                .frame(width: diameter, height: diameter)
            Circle()
                .fill(color)
                .frame(width: 18, height: 18)
            VStack(spacing: 2) {
                Text(control.name)
                    .font(.caption2.weight(.semibold))
                Text(control.triggerLabel)
                    .font(.system(size: 9, design: .monospaced))
                    .opacity(0.8)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(.black.opacity(0.55), in: Capsule())
            .offset(y: diameter / 2 + 16)
        }
    }

    private var lookZone: some View {
        let width = max(screenSize.width * CGFloat(control.size.width), 60)
        let height = max(screenSize.height * CGFloat(control.size.height), 60)
        return ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(color.opacity(0.10))
                .frame(width: width, height: height)
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(color, style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
                .frame(width: width, height: height)
            VStack(spacing: 4) {
                Image(systemName: "scope")
                    .font(.title3)
                Text(control.name)
                    .font(.caption2.weight(.semibold))
                Text(control.triggerLabel)
                    .font(.system(size: 9, design: .monospaced))
                    .opacity(0.8)
            }
            .foregroundStyle(color)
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
