import Combine
import Foundation

@MainActor
final class ProfileStore: ObservableObject {
    @Published var profiles: [Profile]
    @Published var activeProfileID: UUID
    @Published var settings: AppSettings
    @Published var selectedControlID: UUID?

    /// Where state is actually being written, and the last write error if any.
    /// Surfaced in Settings so a sandbox/permission problem is visible instead of silent.
    @Published private(set) var storageLocation: String = "Memory only"
    @Published private(set) var storagePath: String = ""
    @Published private(set) var lastSaveError: String?

    private let stateURL: URL?
    private var pendingSave: Task<Void, Never>?

    init() {
        let resolved = Self.resolveStateURL()
        stateURL = resolved.url
        storageLocation = resolved.label
        storagePath = resolved.url?.path ?? ""

        if let stateURL, let data = try? Data(contentsOf: stateURL),
           let state = try? JSONDecoder().decode(PersistedState.self, from: data),
           !state.profiles.isEmpty {
            profiles = state.profiles
            settings = state.settings
            activeProfileID = state.profiles.contains { $0.id == state.activeProfileID }
                ? state.activeProfileID
                : state.profiles[0].id
        } else {
            let sample = Profile.sample
            profiles = [sample]
            activeProfileID = sample.id
            settings = AppSettings()
        }
    }

    // MARK: - Active profile

    var activeProfile: Profile {
        get {
            if let profile = profiles.first(where: { $0.id == activeProfileID }) {
                return profile
            }
            return profiles.first ?? Profile.blank(name: "Untitled")
        }
        set {
            if let index = profiles.firstIndex(where: { $0.id == activeProfileID }) {
                profiles[index] = newValue
            } else if profiles.isEmpty {
                profiles = [newValue]
                activeProfileID = newValue.id
            } else {
                profiles[0] = newValue
                activeProfileID = newValue.id
            }
        }
    }

    var activeIndex: Int? {
        profiles.firstIndex { $0.id == activeProfileID }
    }

    // MARK: - Profile management

    @discardableResult
    func createProfile(name: String = "New Profile") -> Profile {
        let profile = Profile.blank(name: uniqueName(name))
        profiles.append(profile)
        activeProfileID = profile.id
        save()
        return profile
    }

    @discardableResult
    func duplicate(_ profile: Profile) -> Profile {
        var copy = profile
        copy.id = UUID()
        copy.name = uniqueName("\(profile.name) Copy")
        for index in copy.controls.indices {
            copy.controls[index].id = UUID()
            for stepIndex in copy.controls[index].macroSteps.indices {
                copy.controls[index].macroSteps[stepIndex].id = UUID()
            }
        }
        profiles.append(copy)
        activeProfileID = copy.id
        save()
        return copy
    }

    func delete(_ profile: Profile) {
        guard profiles.count > 1 else { return }
        profiles.removeAll { $0.id == profile.id }
        if activeProfileID == profile.id, let first = profiles.first {
            activeProfileID = first.id
        }
        save()
    }

    func rename(_ profile: Profile, to name: String) {
        guard let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        profiles[index].name = trimmed.isEmpty ? "Untitled" : trimmed
        save()
    }

    func resetToSample() {
        let sample = Profile.sample
        profiles = [sample]
        activeProfileID = sample.id
        selectedControlID = nil
        save()
    }

    func deleteAll() {
        let fresh = Profile.blank(name: "New Profile")
        profiles = [fresh]
        activeProfileID = fresh.id
        selectedControlID = nil
        save()
    }

    // MARK: - Persistence

    /// Picks the first directory we can actually create and write in.
    /// Documents is the documented location; Application Support and the
    /// temporary directory are fallbacks for sandbox setups (e.g. app
    /// playgrounds) where Documents may be unavailable.
    private static func resolveStateURL() -> (url: URL?, label: String) {
        let fileManager = FileManager.default
        let candidates: [(URL?, String)] = [
            (fileManager.urls(for: .documentDirectory, in: .userDomainMask).first, "Documents"),
            (try? fileManager.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true), "Application Support"),
            (fileManager.temporaryDirectory, "Temporary")
        ]

        for (base, label) in candidates {
            guard let base else { continue }
            let directory = base.appendingPathComponent("KeyMapper", isDirectory: true)
            do {
                try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
                let probe = directory.appendingPathComponent(".write-probe")
                try Data([0]).write(to: probe, options: .atomic)
                try? fileManager.removeItem(at: probe)
                return (directory.appendingPathComponent("state.json"), label)
            } catch {
                continue
            }
        }

        return (nil, "Memory only")
    }

    /// Coalesces rapid edits (dragging a control) into one write.
    func scheduleSave() {
        pendingSave?.cancel()
        pendingSave = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            self?.save()
        }
    }

    func save() {
        pendingSave?.cancel()
        pendingSave = nil

        guard let stateURL else {
            lastSaveError = "No writable storage location was found."
            return
        }

        let state = PersistedState(
            profiles: profiles,
            activeProfileID: activeProfileID,
            settings: settings
        )
        do {
            let data = try Self.encoder.encode(state)
            try data.write(to: stateURL, options: .atomic)
            lastSaveError = nil
        } catch {
            lastSaveError = error.localizedDescription
        }
    }

    // MARK: - Import and export

    func exportData(for profile: Profile) throws -> Data {
        try Self.encoder.encode(WireProfile(profile: profile))
    }

    @discardableResult
    func importProfile(from data: Data) throws -> Profile {
        let wire = try JSONDecoder().decode(WireProfile.self, from: data)
        var profile = wire.toProfile()
        profile.id = UUID()
        profile.name = uniqueName(profile.name)
        for index in profile.controls.indices {
            profile.controls[index].id = UUID()
        }
        profiles.append(profile)
        activeProfileID = profile.id
        save()
        return profile
    }

    private func uniqueName(_ base: String) -> String {
        let trimmed = base.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = trimmed.isEmpty ? "Profile" : trimmed
        let existing = Set(profiles.map(\.name))
        guard existing.contains(name) else { return name }

        var suffix = 2
        while existing.contains("\(name) \(suffix)") {
            suffix += 1
        }
        return "\(name) \(suffix)"
    }

    static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return encoder
    }()
}

private struct PersistedState: Codable {
    var profiles: [Profile]
    var activeProfileID: UUID
    var settings: AppSettings
}
