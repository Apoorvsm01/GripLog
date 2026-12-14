import SwiftUI

struct HomeView: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var toast: ToastItem?
    @State private var pendingRunID: UUID?
    @State private var showChecklist = false
    // What the setup row currently shows. It catches up to the store once Home is visible again
    // (no sheet on top), so the ring / count animations play where the user can see them.
    @State private var shownSetup: SetupProgress?
    @State private var setupCard: SetupCardState?

    private var hasSet: Bool { !store.tireSets.isEmpty }

    var body: some View {
        GLScreen(title: store.homeTitle, subtitle: store.homeSubtitle, trailing: { TabHeaderButtons() }) {
            VStack(spacing: GL.s12) {
                setupSection
                if store.showCarOnHome { carCard }
                SetHeroCard()
            }
        }
        .toast(item: $toast) // applied before the dock inset so the toast sits above the dock
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if hasSet { LapDock() }
        }
        .sheet(isPresented: $showChecklist) {
            SetupChecklistSheet(onSelect: openFlow)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.glBGGrouped)
        }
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

    // MARK: Setup row

    private struct SetupSyncKey: Hashable { var progress: SetupProgress; var visible: Bool }
    private enum SetupCardState { case row, allSet, hidden }

    /// Home is on screen: selected tab, no router sheet and no checklist sheet covering it.
    private var homeVisible: Bool { router.selectedTab == .home && router.sheet == nil && !showChecklist }
    private var settleDelay: Duration { reduceMotion ? .zero : .milliseconds(400) }

    /// Closes the checklist sheet, then opens the chosen flow once it has left.
    private func openFlow(_ sheet: AppSheet) {
        showChecklist = false
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            router.sheet = sheet
        }
    }

    private func syncSetup() async {
        guard homeVisible else { return }
        let current = store.setupProgress
        guard setupCard != nil, let shown = shownSetup else {
            shownSetup = current
            setupCard = current.isComplete ? .hidden : .row
            return
        }
        guard shown != current || (current.isComplete && setupCard == .row) else { return }
        if shown != current {
            try? await Task.sleep(for: settleDelay)
            if Task.isCancelled { return }
            withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth) {
                shownSetup = current
                if !current.isComplete { setupCard = .row }
            }
        }
        if current.isComplete {
            try? await Task.sleep(for: .seconds(reduceMotion ? 0.4 : 0.9))
            if Task.isCancelled { return }
            withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth(duration: 0.5)) { setupCard = .allSet }
            try? await Task.sleep(for: .seconds(1.4))
            if Task.isCancelled { return }
            withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth(duration: 0.5)) { setupCard = .hidden }
        }
    }

    @ViewBuilder private var setupSection: some View {
        let card = setupCard ?? (store.setupProgress.isComplete ? .hidden : .row)
        switch card {
        case .row:
            FinishSetupRow(progress: shownSetup ?? store.setupProgress) { showChecklist = true }
                .transition(collapse)
        case .allSet:
            AllSetRow().transition(collapse)
        case .hidden:
            EmptyView()
        }
    }

    private var collapse: AnyTransition {
        reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.92, anchor: .top))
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
}

// MARK: - Finish setup row

extension SetupProgress {
    /// Lowercase-first title of the first incomplete step ("invite your team").
    var nextStepText: String? {
        if !hasTireSet { return "add your tire set" }
        if !hasTeam { return "invite your team" }
        if !hasEvent { return "add an event" }
        return nil
    }
}

private struct FinishSetupRow: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let progress: SetupProgress
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: GL.s12) {
                ring
                VStack(alignment: .leading, spacing: 2) {
                    Text("Finish setup · \(progress.doneCount) of \(SetupProgress.total)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.glTextPrimary)
                        .contentTransition(reduceMotion ? .opacity : .numericText(value: Double(progress.doneCount)))
                        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth, value: progress.doneCount)
                    if let next = progress.nextStepText {
                        Text("Next: \(next)").font(.glRowSub).foregroundStyle(Color.glTextSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.glTextSecondary.opacity(0.75))
                    .accessibilityHidden(true)
            }
            .padding(GL.s12)
            .frame(maxWidth: .infinity, minHeight: GL.rowMinHeight, alignment: .leading)
            .glCardBackground(radius: 16)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(RowPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Finish setup, \(progress.doneCount) of \(SetupProgress.total) done."
                            + (progress.nextStepText.map { " Next: \($0)" } ?? ""))
        .accessibilityAddTraits(.isButton)
    }

    private var ring: some View {
        ZStack {
            Circle().stroke(ContrastAudit.ringTrack, lineWidth: 4)
            Circle()
                .trim(from: 0, to: progress.fraction)
                .stroke(Color.glAccentIcon, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .glAnimation(.spring(response: 0.5, dampingFraction: 0.78), value: progress.fraction)
        }
        .frame(width: 34, height: 34)
        .padding(2)
        .accessibilityHidden(true)
    }
}

// MARK: - Checklist sheet

/// Full checklist (circle fill + drawn tick, progress bar, count pop) shown in a medium sheet from the setup row.
private struct SetupChecklistSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let onSelect: (AppSheet) -> Void

    private var progress: SetupProgress { store.setupProgress }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: GL.s12) {
                HStack {
                    Text("Finish setup").font(.glEmptyTitle).foregroundStyle(Color.glTextPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    countLabel
                }
                GLProgressBar(value: progress.fraction)
                GroupedCard(dividerInset: 46) {
                    ChecklistRow(title: "Add your tire set", subtitle: "Pick tires and how you track them",
                                 isDone: progress.hasTireSet) { onSelect(.addTireSet) }
                    ChecklistRow(title: "Invite your team", subtitle: "Share a code with your drivers",
                                 isDone: progress.hasTeam) { onSelect(.inviteDrivers) }
                    ChecklistRow(title: "Add an event", subtitle: "Import from calendar or add by hand",
                                 isDone: progress.hasEvent) { onSelect(.addEvent) }
                }
            }
            .padding(GL.pad)
            .padding(.top, GL.s12)
        }
    }

    /// "N of 3": the number rolls and pops (1.3 → 1) when it changes.
    private var countLabel: some View {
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

/// "You're all set" single row the setup row briefly becomes before it collapses away.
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
        .glCardBackground(radius: 16)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

#Preview("Setup row states") {
    @Previewable @State var progress = SetupProgress(hasTireSet: false, hasTeam: false, hasEvent: false)
    return VStack(spacing: 16) {
        FinishSetupRow(progress: progress) {}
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
}

#Preview("Checklist sheet") {
    Color.glBGGrouped.ignoresSafeArea()
        .sheet(isPresented: .constant(true)) {
            SetupChecklistSheet { _ in }
                .presentationDetents([.medium])
                .environment(AppStore.previewEmpty)
        }
}

#Preview("Home, no set") {
    NavigationStack { HomeView() }
        .environment(AppStore.previewEmpty)
        .environment(Router())
}

#Preview("Home, set + runs, rotation due") {
    NavigationStack { HomeView() }
        .environment(AppStore.makePreview())
        .environment(Router())
}

#Preview("Home, rotations on (not due)") {
    let s = AppStore.makePreview(); s.rotateEvery = 15
    return NavigationStack { HomeView() }.environment(s).environment(Router())
}

#Preview("Home, rotations off") {
    let s = AppStore.makePreview(); s.tracksRotations = false
    return NavigationStack { HomeView() }.environment(s).environment(Router())
}

#Preview("Home, 3D car on") {
    let s = AppStore.makePreview(); s.showCarOnHome = true
    return NavigationStack { HomeView() }.environment(s).environment(Router())
}
