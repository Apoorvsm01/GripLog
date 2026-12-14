import Foundation

// MARK: - Tire positions & rotation

/// One of the four wheel positions of the car.
enum TirePosition: String, Codable, CaseIterable, Hashable, Identifiable {
    case fl, fr, rl, rr

    var id: String { rawValue }
    /// "FL", "FR", "RL", "RR".
    var short: String { rawValue.uppercased() }
    /// "Front left", "Front right", "Rear left", "Rear right".
    var name: String {
        switch self {
        case .fl: "Front left"
        case .fr: "Front right"
        case .rl: "Rear left"
        case .rr: "Rear right"
        }
    }
}

/// A tire rotation pattern; `mapping` gives, for each current position, the position that tire moves to.
enum RotationPattern: String, CaseIterable, Codable, Hashable, Identifiable {
    case frontToRear, cross, sideSwap

    var id: String { rawValue }
    var title: String {
        switch self {
        case .frontToRear: "Front ↔ Rear"
        case .cross: "Cross"
        case .sideSwap: "Side swap"
        }
    }
    var mapping: [TirePosition: TirePosition] {
        switch self {
        case .frontToRear: [.fl: .rl, .fr: .rr, .rl: .fl, .rr: .fr]
        case .cross: [.fl: .rr, .fr: .rl, .rl: .fr, .rr: .fl]
        case .sideSwap: [.fl: .fr, .fr: .fl, .rl: .rr, .rr: .rl]
        }
    }
}

/// Race (counts toward race laps) or practice.
enum RunKind: String, Codable, CaseIterable, Hashable, Identifiable {
    case race, practice
    var id: String { rawValue }
    var title: String { self == .race ? "Race" : "Practice" }
}

// MARK: - Entities

struct Profile: Codable, Hashable {
    var name: String
    var email: String
    var carMake: String
    var carModel: String
    /// Digits only, e.g. "42".
    var raceNumber: String

    static let `default` = Profile(name: "Kevin Brooks", email: "kevin@mustangracing.com",
                                   carMake: "Mazda", carModel: "MX-5 Miata", raceNumber: "42")

    var firstName: String { name.split(separator: " ").first.map(String.init) ?? name }
    var initial: String { String(firstName.prefix(1)).uppercased() }
    /// "Mazda MX-5 · #42"
    var carSummary: String {
        let model = carModel.split(separator: " ").first.map(String.init) ?? carModel
        let car = [carMake, model].filter { !$0.isEmpty }.joined(separator: " ")
        return raceNumber.isEmpty ? car : "\(car) · #\(raceNumber)"
    }
}

struct TireSet: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String
    var brand: String = ""
    var model: String = ""
    var size: String = ""
    var year: Int = Calendar.current.component(.year, from: .now)
    var isInUse: Bool = false
    /// Total runs logged on this set (maintained by `AppStore.logRun` / `undoRun`).
    var runCount: Int = 0
    var lastRotated: Date?
    /// Where each physical tire currently sits: key = tire's original position, value = current position.
    var positions: [TirePosition: TirePosition] = Dictionary(uniqueKeysWithValues: TirePosition.allCases.map { ($0, $0) })

    /// "Falken RT660 · 2026" (falls back gracefully when fields are empty).
    var detailLine: String {
        let bm = [brand, model].filter { !$0.isEmpty }.joined(separator: " ")
        return bm.isEmpty ? String(year) : "\(bm) · \(year)"
    }
}

struct Run: Codable, Hashable, Identifiable {
    var id = UUID()
    var date: Date = .now
    var eventName: String
    var driver: String
    var setID: UUID?
    var laps: Int
    var kind: RunKind = .race
    var tiresUsed: Set<TirePosition> = Set(TirePosition.allCases)
    var note: String = ""
}

struct RaceEvent: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String
    var date: Date
    var location: String = ""
    var setID: UUID?
    var remind: Bool = true
}

struct Teammate: Codable, Hashable, Identifiable {
    enum Status: String, Codable { case invited, joined }
    var id = UUID()
    var name: String
    var email: String = ""
    var status: Status = .invited
}

struct AppNotification: Codable, Hashable, Identifiable {
    enum Kind: String, Codable { case rotationDue, teammateRun, eventReminder }
    var id = UUID()
    var kind: Kind
    var title: String
    var subtitle: String
    var date: Date

    /// SF Symbol for the icon tile.
    var symbol: String {
        switch kind {
        case .rotationDue: "bell"
        case .teammateRun: "flag"
        case .eventReminder: "calendar"
        }
    }

    /// "2m", "1h", "Yesterday", or a short date.
    func timeText(now: Date = .now) -> String {
        let secs = max(0, now.timeIntervalSince(date))
        if secs < 60 { return "now" }
        if secs < 3600 { return "\(Int(secs / 60))m" }
        if secs < 86_400 { return "\(Int(secs / 3600))h" }
        if Calendar.current.isDateInYesterday(date) { return "Yesterday" }
        return date.formatted(.dateTime.month(.abbreviated).day())
    }
}

/// Setup checklist state ("Finish setup  n of 3").
struct SetupProgress: Hashable {
    var hasTireSet: Bool
    var hasTeam: Bool
    var hasEvent: Bool
    static let total = 3
    var doneCount: Int { [hasTireSet, hasTeam, hasEvent].filter { $0 }.count }
    var fraction: Double { Double(doneCount) / Double(Self.total) }
    var isComplete: Bool { doneCount == Self.total }
    /// "1 of 3"
    var label: String { "\(doneCount) of \(Self.total)" }
}

/// Stable ids for coach tips.
enum TipID {
    static let addSet = "home.addSet"
    static let inviteTeam = "home.inviteTeam"
    static let addEvent = "home.addEvent"
    static let logRun = "home.logRun"
    static let tiresAdd = "tires.add"
    static let eventsAdd = "events.add"
    static let teamInvite = "team.invite"
}
