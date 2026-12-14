import SwiftUI

/// Tabs of the main `TabView`.
enum AppTab: Hashable, CaseIterable {
    case home, tires, events, team
}

/// Global sheets presented by `MainTabView`. Set `router.sheet = .logRun` to present one.
/// Each sheet's content is wrapped in its own `NavigationStack` by `MainTabView`, so feature views
/// must NOT create their own stack (use `NavigationLink`/`navigationDestination` to push).
enum AppSheet: Identifiable, Hashable {
    case addTireSet, logRun, notificationPrimer, settings, notifications
    case rotate(UUID)
    case addEvent, inviteDrivers, joinTeam, editProfile

    var id: String {
        switch self {
        case .addTireSet: "addTireSet"
        case .logRun: "logRun"
        case .notificationPrimer: "notificationPrimer"
        case .settings: "settings"
        case .notifications: "notifications"
        case .rotate(let id): "rotate-\(id.uuidString)"
        case .addEvent: "addEvent"
        case .inviteDrivers: "inviteDrivers"
        case .joinTeam: "joinTeam"
        case .editProfile: "editProfile"
        }
    }
}

/// Cross-tab navigation state. Read with `@Environment(Router.self) var router`.
@Observable
final class Router {
    /// Currently selected tab; assign to switch tabs.
    var selectedTab: AppTab = .home
    /// The one currently presented global sheet (nil = none).
    var sheet: AppSheet?

    func present(_ sheet: AppSheet) { self.sheet = sheet }
    func dismissSheet() { sheet = nil }
    func switchTo(_ tab: AppTab) { selectedTab = tab }
}
