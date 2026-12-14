import Foundation
import Observation

/// The single source of truth. Inject with `.environment(store)`, read with `@Environment(AppStore.self) var store`.
/// Any change to any property is persisted (debounced) to Application Support as JSON.
@Observable @MainActor
final class AppStore {
    // MARK: Flow flags
    var hasSeenOnboarding = false
    var isSignedIn = false
    var seenTips: Set<String> = []
    var askedNotifications = false
    var hasConfirmedProfile = false

    // MARK: Data
    var profile = Profile.default
    var tireSets: [TireSet] = []
    var runs: [Run] = []
    var events: [RaceEvent] = []
    var teamName = "Mustang Racing"
    var teamCode = "MST482"
    var teammates: [Teammate] = []
    var notifications: [AppNotification] = AppStore.seedNotifications()

    // MARK: Settings
    /// `nil` = user hasn't chosen yet (the "Track tire rotations?" step).
    var tracksRotations: Bool?
    var rotateEvery = 9
    var rotationReminders = true
    var teammateLogs = true
    var calendarConnected = false
    /// Show the 3D car card on Home (off by default; the car always shows on Rotate tires).
    var showCarOnHome = false

    @ObservationIgnored private let persistence: Persistence?
    @ObservationIgnored private var saveTask: Task<Void, Never>?

    // MARK: Init

    /// Pass `nil` for an in-memory store (previews, tests).
    init(persistence: Persistence? = .standard) {
        self.persistence = persistence
        if let state = persistence?.load() { apply(state) }
        if persistence != nil { observeChanges() }
    }

    // MARK: Persistence plumbing

    private func makeState() -> PersistedState {
        PersistedState(
            hasSeenOnboarding: hasSeenOnboarding, isSignedIn: isSignedIn, seenTips: seenTips,
            askedNotifications: askedNotifications, profile: profile, tireSets: tireSets, runs: runs,
            events: events, teamName: teamName, teamCode: teamCode, teammates: teammates,
            notifications: notifications, tracksRotations: tracksRotations, rotateEvery: rotateEvery,
            rotationReminders: rotationReminders, teammateLogs: teammateLogs, calendarConnected: calendarConnected,
            hasConfirmedProfile: hasConfirmedProfile, showCarOnHome: showCarOnHome
        )
    }

    private func apply(_ s: PersistedState) {
        hasSeenOnboarding = s.hasSeenOnboarding; isSignedIn = s.isSignedIn; seenTips = s.seenTips
        askedNotifications = s.askedNotifications; profile = s.profile; tireSets = s.tireSets; runs = s.runs
        events = s.events; teamName = s.teamName; teamCode = s.teamCode; teammates = s.teammates
        notifications = s.notifications; tracksRotations = s.tracksRotations; rotateEvery = s.rotateEvery
        rotationReminders = s.rotationReminders; teammateLogs = s.teammateLogs; calendarConnected = s.calendarConnected
        hasConfirmedProfile = s.hasConfirmedProfile; showCarOnHome = s.showCarOnHome
    }

    private func observeChanges() {
        withObservationTracking {
            _ = makeState()
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.scheduleSave()
                self?.observeChanges()
            }
        }
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    /// Write immediately (also called on a 0.4 s debounce after any change).
    func saveNow() { persistence?.save(makeState()) }

    // MARK: Onboarding & auth

    func completeOnboarding() { hasSeenOnboarding = true }

    /// Email sign in: any non-empty email signs the user in.
    @discardableResult
    func signIn(email: String) -> Bool {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        profile.email = trimmed
        isSignedIn = true
        return true
    }

    /// Dummy Apple sign-in: signs in immediately with the default profile. (To continue through
    /// Create account → Your car instead, navigate there and call `finishSignUp()` at the end.)
    func signInWithAppleDummy() { isSignedIn = true }

    /// Stores name/email from the Create account step. Does NOT sign in yet — call `finishSignUp()`
    /// after the "Your car" step so the auth stack isn't torn down mid-flow.
    func createAccount(name: String, email: String) {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !n.isEmpty { profile.name = n }
        let e = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if !e.isEmpty { profile.email = e }
    }

    /// Completes sign-up and enters the main app.
    func finishSignUp() { hasConfirmedProfile = true; isSignedIn = true }

    func updateProfile(_ new: Profile) { profile = new }

    func signOut() { isSignedIn = false }

    /// Wipes all data back to a fresh install (also shows onboarding again).
    func resetAll() {
        apply(PersistedState(notifications: AppStore.seedNotifications()))
        saveNow()
    }

    // MARK: Tire sets

    /// The set shown on Home: the in-use set, else the first set.
    var activeSet: TireSet? { tireSets.first(where: \.isInUse) ?? tireSets.first }

    func tireSet(id: UUID?) -> TireSet? {
        guard let id else { return nil }
        return tireSets.first { $0.id == id }
    }

    /// Adds a set. The first set is automatically in use; marking a new set in use un-marks others.
    @discardableResult
    func addTireSet(_ set: TireSet) -> TireSet {
        var new = set
        if tireSets.isEmpty { new.isInUse = true }
        if new.isInUse { for i in tireSets.indices { tireSets[i].isInUse = false } }
        tireSets.append(new)
        seenTips.insert(TipID.addSet)
        return new
    }

    func updateTireSet(_ set: TireSet) {
        guard let i = tireSets.firstIndex(where: { $0.id == set.id }) else { return }
        tireSets[i] = set
        if set.isInUse { setInUse(id: set.id) }
    }

    /// Deletes a set along with its runs; events referencing it lose their set. Keeps one set in use.
    func deleteTireSet(id: UUID) {
        tireSets.removeAll { $0.id == id }
        runs.removeAll { $0.setID == id }
        for i in events.indices where events[i].setID == id { events[i].setID = nil }
        if !tireSets.isEmpty, !tireSets.contains(where: \.isInUse) { tireSets[0].isInUse = true }
    }

    func setInUse(id: UUID) {
        for i in tireSets.indices { tireSets[i].isInUse = (tireSets[i].id == id) }
    }

    func setTracksRotations(_ on: Bool) { tracksRotations = on }

    /// Applies a rotation pattern to the set's tire positions and stamps `lastRotated = now`
    /// (which resets `runsSinceRotation`).
    func rotate(setID: UUID, pattern: RotationPattern) {
        guard let i = tireSets.firstIndex(where: { $0.id == setID }) else { return }
        let map = pattern.mapping
        var newPositions = tireSets[i].positions
        for (tire, pos) in tireSets[i].positions { newPositions[tire] = map[pos] ?? pos }
        tireSets[i].positions = newPositions
        tireSets[i].lastRotated = .now
        notifications.removeAll { $0.kind == .rotationDue }
    }

    // MARK: Runs

    func runs(for set: TireSet) -> [Run] { runs.filter { $0.setID == set.id } }

    /// Runs on `set` since its last rotation (all runs if never rotated).
    func runsSinceRotation(for set: TireSet) -> Int {
        runs(for: set).filter { run in set.lastRotated.map { run.date > $0 } ?? true }.count
    }

    /// True when rotations are tracked and runs since rotation ≥ `rotateEvery`.
    func isRotationDue(for set: TireSet) -> Bool {
        tracksRotations == true && runsSinceRotation(for: set) >= rotateEvery
    }

    var isActiveSetRotationDue: Bool { activeSet.map(isRotationDue(for:)) ?? false }

    var lapsTotal: Int { runs.reduce(0) { $0 + $1.laps } }

    /// Logs a run (default: all four tires) and returns it so the caller can offer Undo.
    @discardableResult
    func logRun(eventName: String, driver: String, setID: UUID?, laps: Int,
                tiresUsed: Set<TirePosition> = Set(TirePosition.allCases), note: String = "",
                date: Date = .now) -> Run {
        let run = Run(date: date, eventName: eventName, driver: driver, setID: setID, laps: laps,
                      tiresUsed: tiresUsed, note: note)
        runs.append(run)
        if let i = tireSets.firstIndex(where: { $0.id == setID }) { tireSets[i].runCount += 1 }
        return run
    }

    func undoRun(id: UUID) {
        guard let run = runs.first(where: { $0.id == id }) else { return }
        runs.removeAll { $0.id == id }
        if let i = tireSets.firstIndex(where: { $0.id == run.setID }) {
            tireSets[i].runCount = max(0, tireSets[i].runCount - 1)
        }
    }

    /// True right after the first-ever run is saved, before notification permission was asked.
    var shouldShowNotificationPrimer: Bool { !askedNotifications && runs.count == 1 }

    func markAskedNotifications() { askedNotifications = true }

    // MARK: Events

    func addEvent(_ event: RaceEvent) { events.append(event); events.sort { $0.date < $1.date } }
    func deleteEvent(id: UUID) { events.removeAll { $0.id == id } }

    /// Events today or later, soonest first.
    var upcomingEvents: [RaceEvent] {
        let start = Calendar.current.startOfDay(for: .now)
        return events.filter { $0.date >= start }.sorted { $0.date < $1.date }
    }
    /// Past events, most recent first.
    var pastEvents: [RaceEvent] {
        let start = Calendar.current.startOfDay(for: .now)
        return events.filter { $0.date < start }.sorted { $0.date > $1.date }
    }
    /// The event Home's Log laps dock attributes runs to: next upcoming, else the latest past one.
    var currentEvent: RaceEvent? { upcomingEvents.first ?? pastEvents.first }

    /// Adds three sample events (the "Import from Calendar" dummy). Skips ones already present by name.
    func importSampleEvents() {
        let cal = Calendar.current
        func day(_ offset: Int, hour: Int = 8) -> Date {
            let d = cal.date(byAdding: .day, value: offset, to: .now) ?? .now
            return cal.date(bySettingHour: hour, minute: 0, second: 0, of: d) ?? d
        }
        let samples = [
            RaceEvent(name: "Detroit Autocross", date: day(1), location: "Pontiac Silverdome Lot", setID: activeSet?.id),
            RaceEvent(name: "Summit Point Track Day", date: day(14), location: "Summit Point, WV", setID: activeSet?.id),
            RaceEvent(name: "Lime Rock Open House", date: day(-9), location: "Lakeville, CT", setID: activeSet?.id)
        ]
        for s in samples where !events.contains(where: { $0.name == s.name }) { events.append(s) }
        events.sort { $0.date < $1.date }
        calendarConnected = true
    }

    // MARK: Team

    /// Adds invited teammates (name derived from the email prefix). Blank/duplicate emails are skipped.
    func inviteTeammates(emails: [String]) {
        for raw in emails {
            let email = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !email.isEmpty, !teammates.contains(where: { $0.email.lowercased() == email.lowercased() }) else { continue }
            let prefix = email.split(separator: "@").first.map(String.init) ?? email
            teammates.append(Teammate(name: prefix.capitalized, email: email, status: .invited))
        }
    }

    /// Accepts "MST482" or any 6 alphanumerics. Joins the seeded team with two sample teammates.
    @discardableResult
    func joinTeam(code: String) -> Bool {
        let c = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard c.count == 6, c.allSatisfy({ $0.isLetter || $0.isNumber }) else { return false }
        teamCode = c
        teamName = "Mustang Racing"
        if teammates.filter({ $0.status == .joined }).isEmpty {
            teammates.append(Teammate(name: "Alex Rivera", email: "alex@mustangracing.com", status: .joined))
            teammates.append(Teammate(name: "Sam Chen", email: "sam@mustangracing.com", status: .joined))
        }
        return true
    }

    func createNewTeam(name: String) {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        teamName = n.isEmpty ? "My Team" : n
        let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        teamCode = String((0..<6).map { _ in alphabet.randomElement() ?? "A" })
        teammates = []
    }

    // MARK: Tips

    func markTipSeen(_ id: String) { seenTips.insert(id) }
    func isTipSeen(_ id: String) -> Bool { seenTips.contains(id) }
    /// Clears every seen coach tip so the tips appear again ("Show tips again" in Settings).
    func resetTips() { seenTips.removeAll() }

    // MARK: Derived / display

    var setupProgress: SetupProgress {
        SetupProgress(hasTireSet: !tireSets.isEmpty, hasTeam: !teammates.isEmpty, hasEvent: !events.isEmpty)
    }

    /// Always "Home": the set name already heads the set card.
    var homeTitle: String { "Home" }

    /// Home subtitle: "Welcome to GripLog" until set up, else "Detroit Autocross · Kevin".
    var homeSubtitle: String {
        guard !tireSets.isEmpty else { return "Welcome to GripLog" }
        guard let event = currentEvent else { return "\(teamName) · \(profile.firstName)" }
        return "\(event.name) · \(profile.firstName)"
    }

    /// Text for the status pill on the car card.
    var statusLine: String {
        guard let set = activeSet else { return "No tire set yet · add one to start" }
        if tracksRotations == true {
            let n = runsSinceRotation(for: set)
            if isRotationDue(for: set) { return "Rotation due for \(set.name) · \(Self.runs(n))" }
            return "\(set.name) · \(Self.runs(n)) · rotate every \(rotateEvery) runs"
        }
        return "\(set.name) · \(Self.runs(runs(for: set).count))"
    }

    private static func runs(_ n: Int) -> String { n == 1 ? "1 run" : "\(n) runs" }

    /// CSV of all runs for `ShareLink`.
    func csvExport() -> String {
        func esc(_ s: String) -> String {
            s.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" })
                ? "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\"" : s
        }
        let iso = ISO8601DateFormatter()
        var lines = ["Date,Event,Set,Driver,Laps,Tires,Note"]
        for r in runs.sorted(by: { $0.date < $1.date }) {
            let setName = tireSet(id: r.setID)?.name ?? ""
            let tires = TirePosition.allCases.filter { r.tiresUsed.contains($0) }.map(\.short).joined(separator: " ")
            lines.append([iso.string(from: r.date), r.eventName, setName, r.driver, String(r.laps),
                          tires, r.note].map(esc).joined(separator: ","))
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// Writes `csvExport()` to a temp file and returns its URL (for `ShareLink(item:)`).
    func csvExportFileURL() -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("GripLog-tire-data.csv")
        do { try csvExport().write(to: url, atomically: true, encoding: .utf8); return url } catch { return nil }
    }

    // MARK: Seeds & previews

    private static func seedNotifications() -> [AppNotification] {
        let now = Date.now
        return [
            AppNotification(kind: .rotationDue, title: "Rotation due", subtitle: "Rear left is due for rotation",
                            date: now.addingTimeInterval(-120)),
            AppNotification(kind: .teammateRun, title: "Alex logged 3 runs", subtitle: "Set 1 · Detroit Autocross",
                            date: now.addingTimeInterval(-3600)),
            AppNotification(kind: .eventReminder, title: "Event tomorrow", subtitle: "Detroit Autocross · 8:00 AM",
                            date: now.addingTimeInterval(-86_400 - 3600))
        ]
    }

    /// Fully populated in-memory store for `#Preview`.
    static let preview: AppStore = makePreview()

    /// A fresh populated in-memory store (use when a preview needs its own variant).
    static func makePreview() -> AppStore {
        let s = AppStore(persistence: nil)
        s.hasSeenOnboarding = true; s.isSignedIn = true; s.tracksRotations = true; s.askedNotifications = true
        var set1 = TireSet(name: "Set 1", brand: "Falken", model: "RT660", size: "255/40R17", year: 2026, isInUse: true)
        set1.lastRotated = Calendar.current.date(byAdding: .day, value: -20, to: .now)
        let set2 = TireSet(name: "Set 2", brand: "Spares · Falken", model: "RT660", size: "255/40R17", year: 2025)
        s.addTireSet(set1); s.addTireSet(set2)
        s.importSampleEvents()
        s.inviteTeammates(emails: ["alex@mustangracing.com", "sam@mustangracing.com"])
        let laps = [4, 6, 3, 8, 5, 7, 6, 8, 2, 5, 7, 8]
        for (i, n) in laps.enumerated() {
            let date = Calendar.current.date(byAdding: .day, value: -(15 - i), to: .now) ?? .now
            s.logRun(eventName: "Detroit Autocross", driver: "Kevin", setID: set1.id, laps: n, date: date)
        }
        s.seenTips = [TipID.addSet, TipID.inviteTeam, TipID.addEvent, TipID.logRun]
        return s
    }

    /// Signed-in store with nothing set up yet, for empty-state previews.
    static let previewEmpty: AppStore = {
        let s = AppStore(persistence: nil)
        s.hasSeenOnboarding = true; s.isSignedIn = true
        return s
    }()
}
