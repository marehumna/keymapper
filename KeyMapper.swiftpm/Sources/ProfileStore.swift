import Combine
import Foundation

@MainActor
final class ProfileStore: ObservableObject {
    @Published var profiles: [Profile]
    @Published var activeProfileID: UUID
    @Published var settings: AppSettings
    @Published var selectedControlID: UUID?

    private let stateURL: URL
    private var pendingSave: Task<Void, Never>?

    init() {
        let fileManager = FileManager.default
        let base = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        let directory = base.appendingPathComponent("KeyMapper", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        stateURL = directory.appendingPathComponent("state.json")

        if let data = try? Data(contentsOf: stateURL),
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

        let state = PersistedState(
            profiles: profiles,
            activeProfileID: activeProfileID,
            settings: settings
        )
        guard let data = try? Self.encoder.encode(state) else { return }
        try? data.write(to: stateURL, options: .atomic)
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
