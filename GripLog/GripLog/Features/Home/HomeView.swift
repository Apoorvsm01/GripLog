import SwiftUI

struct HomeView: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var toast: ToastItem?
    @State private var pendingRunID: UUID?
    // What the stat tiles and checklist currently show. They catch up to the store once Home is visible again
    // (no sheet on top), so the roll / tick animations play where the user can see them.
    @State private var shownStats: StatsSnapshot?
    @State private var shownSetup: SetupProgress?
    @State private var setupCard: SetupCardState?

    private var hasSet: Bool { !store.tireSets.isEmpty }
    private var hasRuns: Bool { !store.runs.isEmpty }

    var body: some View {
        GLScreen(title: store.homeTitle, subtitle: store.homeSubtitle, trailing: { TabHeaderButtons() }) {
            VStack(spacing: GL.s16) {
                carCard
                primaryAction
                statTiles
                setupSection
            }
        }
        .toast(item: $toast)
        .task(id: StatsSyncKey(stats: currentStats, visible: homeVisible)) { await syncStats() }
        .task(id: SetupSyncKey(progress: store.setupProgress, visible: homeVisible)) { await syncSetup() }
        .onChange(of: store.runs.count) { old, new in
            // A run was just saved (Undo lowers the count and is ignored).
            guard new > old, let run = store.runs.last else { return }
            pendingRunID = run.id
            showPendingToast()
        }
        .onChange(of: router.sheet) { _, _ in showPendingToast() }
    }

    // MARK: Toast

    /// Shows "Run N saved · Undo" once no sheet covers Home (the Log a run sheet is still closing when the run is saved).
    private func showPendingToast() {
        guard let id = pendingRunID, router.sheet == nil,
              let index = store.runs.firstIndex(where: { $0.id == id }) else { return }
        pendingRunID = nil
        withAnimation(reduceMotion ? nil : .smooth) {
            toast = ToastItem(message: "Run \(index + 1) saved", actionTitle: "Undo") {
                store.undoRun(id: id)
            }
        }
    }

    // MARK: Catch-up animations

    private struct StatsSnapshot: Equatable { var raceLaps: Int; var laps: Int }
    private struct StatsSyncKey: Hashable { var raceLaps: Int; var laps: Int; var visible: Bool
        init(stats: StatsSnapshot, visible: Bool) { raceLaps = stats.raceLaps; laps = stats.laps; self.visible = visible } }
    private struct SetupSyncKey: Hashable { var progress: SetupProgress; var visible: Bool }
    private enum SetupCardState { case card, allSet, hidden }

    private var currentStats: StatsSnapshot { StatsSnapshot(raceLaps: store.raceLapsTotal, laps: store.lapsTotal) }
    /// Home is on screen: selected tab and no sheet covering it.
    private var homeVisible: Bool { router.selectedTab == .home && router.sheet == nil }
    private var settleDelay: Duration { reduceMotion ? .zero : .milliseconds(400) }

    private func syncStats() async {
        guard homeVisible else { return }
        let current = currentStats
        guard let shown = shownStats else { shownStats = current; return }
        guard shown != current else { return }
        try? await Task.sleep(for: settleDelay)
        if Task.isCancelled { return }
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth) { shownStats = current }
    }

    private func syncSetup() async {
        guard homeVisible else { return }
        let current = store.setupProgress
        guard setupCard != nil, let shown = shownSetup else {
            // First appearance: show the current state without animating.
            shownSetup = current
            setupCard = current.isComplete ? .hidden : .card
            return
        }
        guard shown != current || (current.isComplete && setupCard == .card) else { return }
        // Back on Home with progress made elsewhere: let the sheet finish leaving, then tick it off.
        if shown != current {
            try? await Task.sleep(for: settleDelay)
            if Task.isCancelled { return }
            withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth) {
                shownSetup = current
                if !current.isComplete { setupCard = .card }
            }
        }
        if current.isComplete {
            try? await Task.sleep(for: .seconds(reduceMotion ? 0.4 : 0.9))
            if Task.isCancelled { return }
            withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth(duration: 0.5)) { setupCard = .allSet }
        }
    }

    @ViewBuilder private var setupSection: some View {
        let card = setupCard ?? (store.setupProgress.isComplete ? .hidden : .card)
        switch card {
        case .card:
            FinishSetupCard(progress: shownSetup ?? store.setupProgress)
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
        case .allSet:
            AllSetRow()
                .transition(reduceMotion ? .opacity
                            : .asymmetric(insertion: .opacity.combined(with: .offset(y: 8)), removal: .opacity))
        case .hidden:
            EmptyView()
        }
    }

    // MARK: Pieces

    private var carCard: some View {
        let due = store.isActiveSetRotationDue
        return CarDiagramCard(
            status: store.statusLine,
            highlighted: due ? Set(TirePosition.allCases) : [],
            onStatusTap: due ? {
                if let set = store.activeSet { router.sheet = .rotate(set.id) }
            } : nil)
    }

    @ViewBuilder private var primaryAction: some View {
        if hasSet {
            PrimaryButton("Log a run") { router.sheet = .logRun }
                .coachTip(id: TipID.logRun, title: "Log your first run",
                          message: "Tap here after each heat. It takes a couple of taps.",
                          arrowEdge: .top, isActive: !hasRuns)
        } else {
            PrimaryButton("Add tire set") { router.sheet = .addTireSet }
                .coachTip(id: TipID.addSet, title: "Add your tire set",
                          message: "Start with your tires so every run is logged to the right set.",
                          arrowEdge: .top)
        }
    }

    @ViewBuilder private var statTiles: some View {
        let stats = shownStats ?? currentStats
        StatTileRow {
            StatTile(icon: "flag", label: "Race Laps", value: "\(stats.raceLaps)")
            StatTile(icon: "repeat", label: "Laps", value: "\(stats.laps)")
            if hasRuns {
                if store.tracksRotations == true {
                    StatTile(icon: "arrow.clockwise", label: "Last Rotated", value: lastRotatedText)
                }
            } else {
                StatTile(icon: "tire", label: "Tire sets", value: "\(store.tireSets.count)")
            }
        }
    }

    private var lastRotatedText: String {
        guard let date = store.activeSet?.lastRotated else { return "Never" }
        return date.formatted(.dateTime.month(.abbreviated).day())
    }
}

// MARK: - Finish setup

private struct FinishSetupCard: View {
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let progress: SetupProgress

    var body: some View {
        VStack(alignment: .leading, spacing: GL.s12) {
            HStack {
                Text("Finish setup").font(.glRowStrong).foregroundStyle(Color.glTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                countLabel
            }
            GLProgressBar(value: progress.fraction)
            VStack(spacing: 0) {
                ChecklistRow(title: "Add your tire set", subtitle: "Pick tires and how you track them",
                             isDone: progress.hasTireSet) { router.sheet = .addTireSet }
                ChecklistRow(title: "Invite your team", subtitle: "Share a code with your drivers",
                             isDone: progress.hasTeam) { router.sheet = .inviteDrivers }
                ChecklistRow(title: "Add an event", subtitle: "Import from calendar or add by hand",
                             isDone: progress.hasEvent) { router.sheet = .addEvent }
            }
        }
        .padding(GL.s12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glCardBackground()
    }
}

extension FinishSetupCard {
    /// "N of 3": the number rolls and pops (1.3 → 1) when it changes.
    fileprivate var countLabel: some View {
        HStack(spacing: 0) {
            Text("\(progress.doneCount)")
                .contentTransition(reduceMotion ? .opacity : .numericText(value: Double(progress.doneCount)))
                .keyframeAnimator(initialValue: 1.0, trigger: progress.doneCount) { content, scale in
                    content.scaleEffect(scale, anchor: .trailing)
                } keyframes: { _ in
                    SpringKeyframe(reduceMotion ? 1 : 1.3, duration: 0.15, spring: .snappy)
                    SpringKeyframe(1, duration: 0.35, spring: .bouncy)
                }
            Text(" of \(SetupProgress.total)")
        }
        .font(.glCaption)
        .foregroundStyle(Color.glTextSecondary)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth, value: progress.doneCount)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(progress.label)
    }
}

/// "You're all set" single row the checklist collapses into.
private struct AllSetRow: View {
    var body: some View {
        HStack(spacing: GL.s12) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 22))
                .foregroundStyle(Color.glAccentIcon)
                .accessibilityHidden(true)
            Text("You're all set").font(.glRowStrong).foregroundStyle(Color.glTextPrimary)
            Spacer(minLength: 0)
        }
        .padding(GL.s12)
        .frame(maxWidth: .infinity, minHeight: GL.rowMinHeight, alignment: .leading)
        .glCardBackground()
        .accessibilityElement(children: .combine)
    }
}

#Preview("Checklist states") {
    @Previewable @State var progress = SetupProgress(hasTireSet: false, hasTeam: false, hasEvent: false)
    return VStack(spacing: 16) {
        FinishSetupCard(progress: progress)
        Button("Complete next step") {
            withAnimation(.smooth) {
                if !progress.hasTireSet { progress.hasTireSet = true }
                else if !progress.hasTeam { progress.hasTeam = true }
                else { progress.hasEvent = true }
            }
        }
        AllSetRow()
    }
    .padding()
    .background(Color.glBGGrouped)
    .environment(Router())
}

#Preview("Populated") {
    NavigationStack { HomeView() }
        .environment(AppStore.preview)
        .environment(Router())
}

#Preview("Empty") {
    NavigationStack { HomeView() }
        .environment(AppStore.previewEmpty)
        .environment(Router())
}
