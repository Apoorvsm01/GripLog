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
    var hasConfirmedProfile = false
    var showCarOnHome = false
}

extension PersistedState {
    /// Tolerant decoding so saves written before newer fields existed still load.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = PersistedState()
        hasSeenOnboarding = try c.decodeIfPresent(Bool.self, forKey: .hasSeenOnboarding) ?? d.hasSeenOnboarding
        isSignedIn = try c.decodeIfPresent(Bool.self, forKey: .isSignedIn) ?? d.isSignedIn
        seenTips = try c.decodeIfPresent(Set<String>.self, forKey: .seenTips) ?? d.seenTips
        askedNotifications = try c.decodeIfPresent(Bool.self, forKey: .askedNotifications) ?? d.askedNotifications
        profile = try c.decodeIfPresent(Profile.self, forKey: .profile) ?? d.profile
        tireSets = try c.decodeIfPresent([TireSet].self, forKey: .tireSets) ?? d.tireSets
        runs = try c.decodeIfPresent([Run].self, forKey: .runs) ?? d.runs
        events = try c.decodeIfPresent([RaceEvent].self, forKey: .events) ?? d.events
        teamName = try c.decodeIfPresent(String.self, forKey: .teamName) ?? d.teamName
        teamCode = try c.decodeIfPresent(String.self, forKey: .teamCode) ?? d.teamCode
        teammates = try c.decodeIfPresent([Teammate].self, forKey: .teammates) ?? d.teammates
        notifications = try c.decodeIfPresent([AppNotification].self, forKey: .notifications) ?? d.notifications
        tracksRotations = try c.decodeIfPresent(Bool.self, forKey: .tracksRotations)
        rotateEvery = try c.decodeIfPresent(Int.self, forKey: .rotateEvery) ?? d.rotateEvery
        rotationReminders = try c.decodeIfPresent(Bool.self, forKey: .rotationReminders) ?? d.rotationReminders
        teammateLogs = try c.decodeIfPresent(Bool.self, forKey: .teammateLogs) ?? d.teammateLogs
        calendarConnected = try c.decodeIfPresent(Bool.self, forKey: .calendarConnected) ?? d.calendarConnected
        hasConfirmedProfile = try c.decodeIfPresent(Bool.self, forKey: .hasConfirmedProfile) ?? d.hasConfirmedProfile
        showCarOnHome = try c.decodeIfPresent(Bool.self, forKey: .showCarOnHome) ?? d.showCarOnHome
    }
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
