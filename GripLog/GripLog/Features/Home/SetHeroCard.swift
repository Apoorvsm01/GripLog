import SwiftUI

/// Home hero: dark ink card for the active tire set (laps total, laps-per-run chart, rotation chip, mini stats),
/// or an empty state with "Add tire set" when there is no set yet.
struct SetHeroCard: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .largeTitle) private var bigNumber: CGFloat = 46
    @ScaledMetric(relativeTo: .caption2) private var microSize: CGFloat = 10

    private let secondary = Color.white.opacity(0.75)

    var body: some View {
        Group {
            if let set = store.activeSet { populated(set) } else { empty }
        }
        .padding(GL.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.glInk, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: Empty

    private var empty: some View {
        VStack(alignment: .leading, spacing: GL.s8) {
            Text("No tire set yet").font(.glEmptyTitle).foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            Text("Add your tires so every run is logged to the right set.")
                .font(.glRow).foregroundStyle(secondary)
                .fixedSize(horizontal: false, vertical: true)
            PrimaryButton("Add tire set") { router.sheet = .addTireSet }
                .padding(.top, GL.s8)
                .coachTip(id: TipID.addSet, title: "Add your tire set",
                          message: "Start with your tires so every run is logged to the right set.",
                          arrowEdge: .top)
        }
    }

    // MARK: Populated

    fileprivate struct Bar: Identifiable, Equatable { let id: UUID; let laps: Int }

    private enum RotationChip { case due, justRotated(Int), remaining(Int)
        var isDue: Bool { if case .due = self { return true } else { return false } }
    }

    private func rotationChip(for set: TireSet) -> RotationChip? {
        guard store.tracksRotations == true else { return nil }
        if store.isRotationDue(for: set) { return .due }
        let since = store.runsSinceRotation(for: set)
        if set.lastRotated != nil && since == 0 { return .justRotated(store.rotateEvery) }
        return .remaining(max(0, store.rotateEvery - since))
    }

    private func chipText(_ chip: RotationChip) -> String {
        switch chip {
        case .due: "Rotation due"
        case .justRotated(let n): "Rotated · next after \(n) runs"
        case .remaining(let n): n == 1 ? "Rotate after 1 more run" : "Rotate after \(n) more runs"
        }
    }

    @ViewBuilder private func populated(_ set: TireSet) -> some View {
        let runs = store.runs(for: set).sorted { $0.date < $1.date }
        let total = runs.reduce(0) { $0 + $1.laps }
        let bars = runs.suffix(8).map { Bar(id: $0.id, laps: $0.laps) }
        let chip = rotationChip(for: set)
        let lastDay = runs.last.map { $0.date.formatted(.dateTime.weekday(.abbreviated)) } ?? "—"
        let name = [set.brand, set.model].filter { !$0.isEmpty }.joined(separator: " ")
        let title = name.isEmpty ? set.name : "\(set.name) · \(name)"

        VStack(alignment: .leading, spacing: GL.s12) {
            topRow(title: title, inUse: set.isInUse)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(summary(set: set, name: name, total: total, runs: runs, chip: chip, day: lastDay))

            mainRow(total: total, bars: bars).accessibilityHidden(true)

            if let chip { chipView(chip, set: set) }

            miniStats(runs: runs.count, sets: store.tireSets.count, day: lastDay).accessibilityHidden(true)
        }
    }

    private func summary(set: TireSet, name: String, total: Int, runs: [Run], chip: RotationChip?, day: String) -> String {
        var parts = [name.isEmpty ? set.name : "\(set.name), \(name)"]
        if set.isInUse { parts[0] += ", in use" }
        parts.append("\(total) laps on this set")
        if let last = runs.last { parts.append("Last run \(last.laps) \(last.laps == 1 ? "lap" : "laps")") }
        if let chip, !chip.isDue { parts.append(chipText(chip)) }
        parts.append("\(runs.count) \(runs.count == 1 ? "run" : "runs") on this set, \(store.tireSets.count) \(store.tireSets.count == 1 ? "set" : "sets")")
        if !runs.isEmpty { parts.append("last run \(day)") }
        return parts.joined(separator: ". ") + "."
    }

    private func topRow(title: String, inUse: Bool) -> some View {
        HStack(alignment: .top, spacing: GL.s8) {
            Text(title).font(.glRowSub).foregroundStyle(secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: GL.s8)
            if inUse {
                Text("IN USE")
                    .font(.system(size: 11, weight: .semibold)).tracking(0.5)
                    .foregroundStyle(Color.glAccentOnDark)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Color.glPill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .fixedSize()
            }
        }
    }

    private func mainRow(total: Int, bars: [Bar]) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: GL.s12))
            : AnyLayout(HStackLayout(alignment: .bottom, spacing: GL.s12))
        return layout {
            VStack(alignment: .leading, spacing: 0) {
                Text("\(total)")
                    .font(.system(size: bigNumber, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .contentTransition(reduceMotion ? .opacity : .numericText(value: Double(total)))
                    .animation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth, value: total)
                Text("laps on this set").font(.caption).foregroundStyle(secondary)
            }
            if !typeSize.isAccessibilitySize { Spacer(minLength: GL.s8) }
            VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 4) {
                LapsBarChart(bars: bars, reduceMotion: reduceMotion)
                Text("laps per run").font(.system(size: microSize)).foregroundStyle(secondary)
            }
        }
    }

    @ViewBuilder private func chipView(_ chip: RotationChip, set: TireSet) -> some View {
        let label = HStack(spacing: 6) {
            Image(systemName: "arrow.clockwise").font(.system(size: 11, weight: .semibold))
                .accessibilityHidden(true)
            Text(chipText(chip))
                .contentTransition(.opacity)
        }
        .font(.caption)
        .foregroundStyle(Color.glAccentOnDark)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(Color.glAccentOnDark.opacity(0.16), in: Capsule())
        .glAnimation(.smooth, value: chipText(chip))

        if chip.isDue {
            Button { router.sheet = .rotate(set.id) } label: {
                label.frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Rotation due")
            .accessibilityHint("Opens Rotate tires")
        } else {
            label.accessibilityHidden(true)
        }
    }

    private func miniStats(runs: Int, sets: Int, day: String) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 8))
            : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            miniTile("Runs", "\(runs)", numeric: Double(runs))
            miniTile("Sets", "\(sets)", numeric: Double(sets))
            miniTile("Last run", day, numeric: nil)
        }
    }

    private func miniTile(_ label: String, _ value: String, numeric: Double?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.title3.weight(.semibold)).monospacedDigit().foregroundStyle(.white)
                .contentTransition(reduceMotion || numeric == nil ? .opacity : .numericText(value: numeric ?? 0))
                .animation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth, value: value)
            Text(label).font(.caption).foregroundStyle(secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, GL.s12).padding(.vertical, 10)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// Plain-shape bar chart: bars 11 pt wide, 5 pt apart, max height 56 pt scaled to the largest bar in view.
/// The newest bar is accent, older ones white 22%. New bars grow with a spring (Reduce Motion: crossfade).
private struct LapsBarChart: View {
    let bars: [SetHeroCard.Bar]
    let reduceMotion: Bool
    private let maxHeight: CGFloat = 56

    var body: some View {
        let maxLaps = max(1, bars.map(\.laps).max() ?? 1)
        HStack(alignment: .bottom, spacing: 5) {
            ForEach(bars) { bar in
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(bar.id == bars.last?.id ? Color.glAccentOnDark : Color.white.opacity(0.22))
                    .frame(width: 11, height: max(4, maxHeight * CGFloat(bar.laps) / CGFloat(maxLaps)))
                    .transition(reduceMotion ? .opacity
                                : .scale(scale: 0.01, anchor: .bottom).combined(with: .opacity))
            }
        }
        .frame(height: maxHeight, alignment: .bottom)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.45, dampingFraction: 0.75),
                   value: bars)
        .accessibilityHidden(true)
    }
}

// MARK: - Previews

#Preview("Set, rotations on, not due") {
    let s = AppStore.makePreview(); s.rotateEvery = 15
    return SetHeroCard().padding().background(Color.glBGGrouped)
        .environment(s).environment(Router())
}

#Preview("Set, rotation due") {
    SetHeroCard().padding().background(Color.glBGGrouped)
        .environment(AppStore.makePreview()).environment(Router())
}

#Preview("Set, rotations off") {
    let s = AppStore.makePreview(); s.tracksRotations = false
    return SetHeroCard().padding().background(Color.glBGGrouped)
        .environment(s).environment(Router())
}

#Preview("No set") {
    SetHeroCard().padding().background(Color.glBGGrouped)
        .environment(AppStore.previewEmpty).environment(Router())
}
