import SwiftUI

struct HomeView: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var toast: ToastItem?
    @State private var pendingRunID: UUID?

    private var hasSet: Bool { !store.tireSets.isEmpty }
    private var hasRuns: Bool { !store.runs.isEmpty }

    var body: some View {
        GLScreen(title: store.homeTitle, subtitle: store.homeSubtitle, trailing: { TabHeaderButtons() }) {
            VStack(spacing: GL.s16) {
                carCard
                primaryAction
                statTiles
                if !store.setupProgress.isComplete {
                    FinishSetupCard(progress: store.setupProgress)
                }
            }
        }
        .toast(item: $toast)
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
        StatTileRow {
            StatTile(icon: "flag", label: "Race Laps", value: "\(store.raceLapsTotal)")
            StatTile(icon: "repeat", label: "Laps", value: "\(store.lapsTotal)")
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
    let progress: SetupProgress

    var body: some View {
        VStack(alignment: .leading, spacing: GL.s12) {
            HStack {
                Text("Finish setup").font(.glRowStrong).foregroundStyle(Color.glTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text(progress.label).font(.glCaption).foregroundStyle(Color.glTextSecondary)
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
