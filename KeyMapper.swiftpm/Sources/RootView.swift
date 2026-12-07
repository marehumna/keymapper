import SwiftUI

enum AppTab: Hashable, Sendable {
    case profiles
    case layout
    case macros
    case test
    case settings
}

@MainActor
struct RootView: View {
    @StateObject private var store = ProfileStore()
    @State private var selection: AppTab = .layout
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView(selection: $selection) {
            NavigationStack {
                ProfilesView()
            }
            .tabItem {
                Label("Profiles", systemImage: "square.stack.3d.up")
            }
            .tag(AppTab.profiles)

            NavigationStack {
                LayoutEditorView()
            }
            .tabItem {
                Label("Layout", systemImage: "rectangle.3.group")
            }
            .tag(AppTab.layout)

            NavigationStack {
                MacrosView()
            }
            .tabItem {
                Label("Macros", systemImage: "bolt")
            }
            .tag(AppTab.macros)

            NavigationStack {
                TestBenchView()
            }
            .tabItem {
                Label("Test", systemImage: "keyboard")
            }
            .tag(AppTab.test)

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape")
            }
            .tag(AppTab.settings)
        }
        .environmentObject(store)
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
