import Foundation

/// Everything the app persists, as one Codable snapshot.
struct PersistedState: Codable {
    var hasSeenOnboarding = false
    var isSignedIn = false
    var seenTips: Set<String> = []
    var askedNotifications = false
    var profile = Profile.default
    var tireSets: [TireSet] = []
    var runs: [Run] = []
    var events: [RaceEvent] = []
    var teamName = "Mustang Racing"
    var teamCode = "MST482"
    var teammates: [Teammate] = []
    var notifications: [AppNotification] = []
    var tracksRotations: Bool?
    var rotateEvery = 9
    var rotationReminders = true
    var teammateLogs = true
    var calendarConnected = false
}

/// JSON-on-disk persistence in Application Support.
struct Persistence {
    let url: URL

    /// `Application Support/GripLog/state.json`.
    static let standard: Persistence = {
        let base = (try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                 appropriateFor: nil, create: true))
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("GripLog", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return Persistence(url: dir.appendingPathComponent("state.json"))
    }()

    func load() -> PersistedState? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(PersistedState.self, from: data)
    }

    func save(_ state: PersistedState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: url, options: .atomic)
    }

    func delete() { try? FileManager.default.removeItem(at: url) }
}
