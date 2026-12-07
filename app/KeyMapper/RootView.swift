import AdaptiveAppShell
import SwiftUI

enum AppTab: Hashable, Sendable {
    case profiles
    case layout
    case macros
    case test
    case settings
}

enum AppRoute: Hashable, Sendable {
    case placeholder
}

struct RootView: View {
    @State private var shellState = AdaptiveShellState<AppTab, AppRoute>(selection: .layout)
    @State private var store = ProfileStore()
    @Environment(\.scenePhase) private var scenePhase

    private let sections: [AdaptiveShellSection<AppTab>] = [
        AdaptiveShellSection(id: "workspace", items: [
            AdaptiveShellItem(
                id: .profiles,
                title: "Profiles",
                systemImage: "square.stack.3d.up",
                selectedSystemImage: "square.stack.3d.up.fill"
            ),
            AdaptiveShellItem(
                id: .layout,
                title: "Layout",
                systemImage: "rectangle.3.group",
                selectedSystemImage: "rectangle.3.group.fill"
            ),
            AdaptiveShellItem(
                id: .macros,
                title: "Macros",
                systemImage: "bolt",
                selectedSystemImage: "bolt.fill"
            )
        ]),
        AdaptiveShellSection(id: "run", items: [
            AdaptiveShellItem(
                id: .test,
                title: "Test",
                systemImage: "keyboard",
                selectedSystemImage: "keyboard.fill"
            ),
            AdaptiveShellItem(
                id: .settings,
                title: "Settings",
                systemImage: "gearshape",
                selectedSystemImage: "gearshape.fill"
            )
        ])
    ]

    var body: some View {
        AdaptiveAppShell(
            title: "KeyMapper",
            sections: sections,
            state: shellState,
            content: { item, _ in
                switch item.id {
                case .profiles:
                    ProfilesView()
                case .layout:
                    LayoutEditorView()
                case .macros:
                    MacrosView()
                case .test:
                    TestBenchView()
                case .settings:
                    SettingsView()
                }
            },
            destination: { _ in
                EmptyView()
            }
        )
        .environment(store)
        .adaptiveShellTheme(.classic)
        .onChange(of: store.profiles) { store.scheduleSave() }
        .onChange(of: store.settings) { store.scheduleSave() }
        .onChange(of: store.activeProfileID) { store.save() }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                store.save()
            }
        }
    }
}
