import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct ProfilesView: View {
    @EnvironmentObject private var store: ProfileStore

    @State private var showingNew = false
    @State private var newName = ""

    @State private var renameTarget: Profile?
    @State private var renameText = ""
    @State private var showingRename = false

    @State private var exportDocument: ProfileDocument?
    @State private var exportName = "profile"
    @State private var showingExporter = false

    @State private var showingImporter = false
    @State private var errorMessage = ""
    @State private var showingError = false

    private var profile: Profile { store.activeProfile }

    var body: some View {
        List {
            Section("Active Profile") {
                activeCard
            }

            Section("Profiles") {
                ForEach(store.profiles) { item in
                    Button {
                        store.activeProfileID = item.id
                    } label: {
                        row(item)
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .trailing) {
                        if store.profiles.count > 1 {
                            Button(role: .destructive) {
                                store.delete(item)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                    .contextMenu {
                        Button {
                            beginRename(item)
                        } label: {
                            Label("Rename", systemImage: "pencil")
                        }
                        Button {
                            store.duplicate(item)
                        } label: {
                            Label("Duplicate", systemImage: "plus.square.on.square")
                        }
                        Button {
                            export(item)
                        } label: {
                            Label("Export JSON", systemImage: "square.and.arrow.up")
                        }
                        if store.profiles.count > 1 {
                            Divider()
                            Button(role: .destructive) {
                                store.delete(item)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }

            Section {
                Button {
                    newName = ""
                    showingNew = true
                } label: {
                    Label("New Profile", systemImage: "plus")
                }
                Button {
                    showingImporter = true
                } label: {
                    Label("Import Profile…", systemImage: "square.and.arrow.down")
                }
            }
        }
        .navigationTitle("Profiles")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button {
                        newName = ""
                        showingNew = true
                    } label: {
                        Label("New Profile", systemImage: "plus")
                    }
                    Button {
                        showingImporter = true
                    } label: {
                        Label("Import JSON…", systemImage: "square.and.arrow.down")
                    }
                    Button {
                        export(profile)
                    } label: {
                        Label("Export Active Profile", systemImage: "square.and.arrow.up")
                    }
                } label: {
                    Label("Actions", systemImage: "ellipsis.circle")
                }
            }
        }
        .alert("New Profile", isPresented: $showingNew) {
            TextField("Name", text: $newName)
            Button("Create") {
                store.createProfile(name: newName)
            }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Rename Profile", isPresented: $showingRename) {
            TextField("Name", text: $renameText)
            Button("Save") {
                if let renameTarget {
                    store.rename(renameTarget, to: renameText)
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: [.json]
        ) { result in
            handleImport(result)
        }
        .fileExporter(
            isPresented: $showingExporter,
            document: exportDocument,
            contentType: .json,
            defaultFilename: exportName
        ) { _ in
            exportDocument = nil
        }
        .alert("Something went wrong", isPresented: $showingError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }

    private var activeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(profile.name)
                        .font(.headline)
                    Text("\(profile.controls.count) controls · \(profile.isLandscape ? "Landscape" : "Portrait")")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    export(profile)
                } label: {
                    Label("Export", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.bordered)
            }

            if profile.validationIssues.isEmpty {
                Label("Ready to test", systemImage: "checkmark.seal.fill")
                    .font(.caption)
                    .foregroundStyle(.green)
            } else {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(profile.validationIssues, id: \.self) { issue in
                        Label(issue, systemImage: "exclamationmark.triangle")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func row(_ item: Profile) -> some View {
        HStack(spacing: 12) {
            Image(systemName: item.id == store.activeProfileID ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(item.id == store.activeProfileID ? Color.accentColor : Color.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.headline)
                Text("\(item.controls.count) controls · \(item.isLandscape ? "Landscape" : "Portrait")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if !item.validationIssues.isEmpty {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
            }
        }
        .contentShape(Rectangle())
    }

    private func beginRename(_ item: Profile) {
        renameTarget = item
        renameText = item.name
        showingRename = true
    }

    private func export(_ item: Profile) {
        do {
            let data = try store.exportData(for: item)
            exportDocument = ProfileDocument(data: data)
            let base = item.name
                .lowercased()
                .replacingOccurrences(of: " ", with: "-")
                .replacingOccurrences(of: "/", with: "-")
            exportName = base.isEmpty ? "profile" : base
            showingExporter = true
        } catch {
            errorMessage = error.localizedDescription
            showingError = true
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            let scoped = url.startAccessingSecurityScopedResource()
            defer {
                if scoped {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            do {
                let data = try Data(contentsOf: url)
                try store.importProfile(from: data)
            } catch {
                errorMessage = error.localizedDescription
                showingError = true
            }
        case .failure(let error):
            let nsError = error as NSError
            if nsError.domain == NSCocoaErrorDomain, nsError.code == NSUserCancelledError {
                return
            }
            errorMessage = error.localizedDescription
            showingError = true
        }
    }
}
