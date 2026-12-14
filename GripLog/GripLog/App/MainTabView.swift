import SwiftUI

/// Native iOS 26 tab bar + global sheet presentation + the two tab-pointing home coach tips.
struct MainTabView: View {
    @Environment(AppStore.self) private var store
    @State private var router = Router()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var tabBarClearance: CGFloat = 64
    @State private var displayedTip: TabTip?
    @State private var tipPresented = false
    @State private var tipTask: Task<Void, Never>?

    var body: some View {
        TabView(selection: $router.selectedTab) {
            Tab("Home", systemImage: "house.fill", value: AppTab.home) {
                NavigationStack { HomeView() }
            }
            Tab("Tires", systemImage: "tire", value: AppTab.tires) {
                NavigationStack { TiresView() }
            }
            Tab("Events", systemImage: "calendar", value: AppTab.events) {
                NavigationStack { EventsView() }
            }
            Tab("Team", systemImage: "person.2.fill", value: AppTab.team) {
                NavigationStack { TeamView() }
            }
        }
        .tint(.glAccentIcon) // darker accent: selected tab labels are small text (>= 4.5:1)
        .environment(router)
        .overlay(alignment: .bottom) { tabTip }
        .sheet(item: $router.sheet) { sheet in
            sheetContent(sheet)
                .environment(store)
                .environment(router)
        }
    }

    // MARK: Tab-pointing tips (owned here because they point at native tab bar items)

    /// Which tab-pointing tip to show on Home, in order: invite team → add event.
    private var pendingTabTip: (id: String, title: String, message: String, tabIndex: Int)? {
        guard router.selectedTab == .home, router.sheet == nil, store.isTipSeen(TipID.addSet) else { return nil }
        // Never overlap Home's own "Log your first run" tip.
        guard store.tireSets.isEmpty || store.isTipSeen(TipID.logRun) else { return nil }
        if !store.isTipSeen(TipID.inviteTeam) {
            return (TipID.inviteTeam, "Invite your team",
                    "Share a code so your drivers see the same tires and runs.", 3)
        }
        if !store.isTipSeen(TipID.addEvent) {
            return (TipID.addEvent, "Add your first event",
                    "Group runs by race day to compare sets and conditions.", 2)
        }
        return nil
    }

    /// Content of the tab tip currently mounted (kept while it shrinks away).
    private struct TabTip: Equatable {
        let id: String, title: String, message: String, tabIndex: Int
    }

    private var pendingTip: TabTip? {
        pendingTabTip.map { TabTip(id: $0.id, title: $0.title, message: $0.message, tabIndex: $0.tabIndex) }
    }

    @ViewBuilder private var tabTip: some View {
        GeometryReader { geo in
            if let tip = displayedTip {
                let bubbleWidth = min(geo.size.width - 32, 340)
                // Tab bar items are evenly spread across the (inset) bar; aim at the centre of the target tab.
                let tabCenter = (geo.size.width - 32) * (Double(tip.tabIndex) + 0.5) / 4 + 16
                let rawOffset = tabCenter - geo.size.width / 2
                let limit = bubbleWidth / 2 - 28
                CoachBubble(isPresented: tipPresented, title: tip.title, message: tip.message, arrowEdge: .bottom,
                            arrowOffset: max(-limit, min(limit, rawOffset)), width: bubbleWidth) {
                    CoachTipGate.noteDismissal()
                    store.markTipSeen(tip.id)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 8)
            }
        }
        .safeAreaPadding(.bottom, tabBarClearance) // clear the floating tab bar
        .allowsHitTesting(displayedTip != nil)
        .onChange(of: pendingTip, initial: true) { _, _ in advanceTip() }
    }

    /// Shrinks the current tip into its arrow, then (after the shared 0.45 s gap, handled by `CoachBubble`) shows the next one.
    private func advanceTip() {
        tipTask?.cancel()
        tipTask = Task { @MainActor in
            if let current = displayedTip, current != pendingTip {
                tipPresented = false
                try? await Task.sleep(for: .milliseconds(260))
                if Task.isCancelled { return }
                displayedTip = nil
            }
            if displayedTip == nil, let next = pendingTip {
                displayedTip = next
                tipPresented = true
            }
        }
    }

    // MARK: Sheets

    @ViewBuilder private func sheetContent(_ sheet: AppSheet) -> some View {
        switch sheet {
        case .addTireSet: NavigationStack { AddTireSetFlow() }
        case .logRun:
            NavigationStack { LogRunView() }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        case .notificationPrimer:
            NavigationStack { NotificationPrimerView() }
                .presentationDetents([.large])
        case .settings: NavigationStack { SettingsView() }
        case .notifications: NavigationStack { NotificationsView() }
        case .rotate(let id): NavigationStack { RotateTiresView(setID: id) }
        case .addEvent: NavigationStack { AddEventView() }
        case .inviteDrivers: NavigationStack { InviteDriversView() }
        case .joinTeam: NavigationStack { JoinTeamView() }
        case .editProfile: NavigationStack { CarProfileView(isEditing: true) }
        }
    }
}

#Preview { MainTabView().environment(AppStore.previewEmpty) }
