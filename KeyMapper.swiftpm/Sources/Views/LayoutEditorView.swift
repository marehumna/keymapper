import SwiftUI
import UIKit

struct LayoutEditorView: View {
    @EnvironmentObject private var store: ProfileStore
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var selectedID: Control.ID?
    @State private var showingInspector = false

    private let canvasSpace = "layout-canvas"

    private var profile: Profile { store.activeProfile }

    private var profileBinding: Binding<Profile> {
        Binding(
            get: { store.activeProfile },
            set: { store.activeProfile = $0 }
        )
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                header
                Divider()
                GeometryReader { proxy in
                    let rect = fittedScreenRect(in: proxy.size)
                    ZStack(alignment: .topLeading) {
                        Color(uiColor: .systemGroupedBackground)
                        if store.settings.showGrid {
                            grid
                        }
                        screen(rect: rect)
                    }
                    .coordinateSpace(name: canvasSpace)
                }
            }

            if horizontalSizeClass == .regular {
                Divider()
                ControlInspector(profile: profileBinding, selectedID: $selectedID)
                    .frame(width: 320)
            }
        }
        .navigationTitle("Layout")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                addMenu
            }
            if horizontalSizeClass == .compact {
                ToolbarItem(placement: .secondaryAction) {
                    Button {
                        showingInspector = true
                    } label: {
                        Label("Inspector", systemImage: "slider.horizontal.3")
                    }
                    .disabled(selectedID == nil)
                }
            }
        }
        .sheet(isPresented: $showingInspector) {
            NavigationStack {
                ControlInspector(profile: profileBinding, selectedID: $selectedID)
                    .navigationTitle("Control")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showingInspector = false }
                        }
                    }
            }
        }
        .onChange(of: store.activeProfileID) { _, _ in
            selectedID = nil
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(profile.name)
                    .font(.headline)
                HStack(spacing: 8) {
                    Text("\(profile.controls.count) controls")
                    if !profile.validationIssues.isEmpty {
                        Label("\(profile.validationIssues.count)", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                var value = profile
                value.isLandscape.toggle()
                profileBinding.wrappedValue = value
            } label: {
                Label(
                    profile.isLandscape ? "Landscape" : "Portrait",
                    systemImage: profile.isLandscape ? "rectangle.landscape" : "rectangle.portrait"
                )
            }
            .buttonStyle(.bordered)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: - Canvas

    private var grid: some View {
        Canvas { context, size in
            let step: CGFloat = 24
            var path = Path()

            var x: CGFloat = 0
            while x <= size.width {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
                x += step
            }

            var y: CGFloat = 0
            while y <= size.height {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
                y += step
            }

            context.stroke(path, with: .color(Color.secondary.opacity(0.12)), lineWidth: 0.5)
        }
        .allowsHitTesting(false)
    }

    private func fittedScreenRect(in size: CGSize) -> CGRect {
        let aspect: CGFloat = profile.isLandscape ? 4.0 / 3.0 : 3.0 / 4.0
        let padding: CGFloat = 28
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

    private func screen(rect: CGRect) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.black)
                .frame(width: rect.width, height: rect.height)

            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(red: 0.05, green: 0.05, blue: 0.07))
                .frame(width: max(rect.width - 10, 1), height: max(rect.height - 10, 1))

            if profile.controls.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "plus.circle")
                        .font(.largeTitle)
                    Text("Add a control with +")
                        .font(.callout)
                }
                .foregroundStyle(.white.opacity(0.5))
            }

            ForEach(profile.controls) { control in
                ControlMarker(
                    control: control,
                    screenSize: rect.size,
                    isSelected: control.id == selectedID
                )
                .position(
                    x: CGFloat(control.point.x) * rect.width,
                    y: CGFloat(control.point.y) * rect.height
                )
                .gesture(dragGesture(for: control, in: rect))
            }
        }
        .frame(width: rect.width, height: rect.height)
        .position(x: rect.midX, y: rect.midY)
    }

    private func dragGesture(for control: Control, in rect: CGRect) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named(canvasSpace))
            .onChanged { value in
                var profile = profileBinding.wrappedValue
                guard let index = profile.controls.firstIndex(where: { $0.id == control.id }) else {
                    return
                }
                let x = Double((value.location.x - rect.minX) / max(rect.width, 1))
                let y = Double((value.location.y - rect.minY) / max(rect.height, 1))
                profile.controls[index].point = NormalizedPoint(x: snap(x), y: snap(y)).clamped()
                profileBinding.wrappedValue = profile
                selectedID = control.id
            }
    }

    private func snap(_ value: Double) -> Double {
        guard store.settings.snapToGrid else { return value }
        let step = 0.025
        return (value / step).rounded() * step
    }

    // MARK: - Adding controls

    private var addMenu: some View {
        Menu {
            ForEach(ControlKind.allCases) { kind in
                Button {
                    add(kind)
                } label: {
                    Label(kind.title, systemImage: kind.symbol)
                }
            }
        } label: {
            Label("Add", systemImage: "plus")
        }
    }

    private func add(_ kind: ControlKind) {
        var profile = profileBinding.wrappedValue
        let control = Control(
            kind: kind,
            name: kind.title,
            point: .center,
            size: kind == .look ? .zone : .small,
            key: "",
            activationKey: kind == .look ? "AltLeft" : "",
            sensitivity: store.settings.defaultSensitivity,
            durationMS: store.settings.defaultTapDuration,
            macroSteps: kind == .macro ? [MacroStep(kind: .tap)] : []
        )
        profile.controls.append(control)
        profileBinding.wrappedValue = profile
        selectedID = control.id
        Haptics.tap(enabled: store.settings.haptics)
    }
}
