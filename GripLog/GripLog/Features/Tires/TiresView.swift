import SwiftUI

struct TiresView: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router

    private var subtitle: String {
        let n = store.tireSets.count
        guard n > 0 else { return store.teamName }
        return "\(store.teamName) · \(n) \(n == 1 ? "set" : "sets")"
    }

    var body: some View {
        if store.tireSets.isEmpty {
            emptyState
        } else {
            list
        }
    }

    private var emptyState: some View {
        GLScreen(
            title: "Tires",
            subtitle: subtitle,
            scrolls: false,
            trailing: { TabHeaderButtons() },
            bottomBar: {
                PrimaryButton("Add tire set") { router.present(.addTireSet) }
                    .coachTip(
                        id: TipID.tiresAdd,
                        title: "Add your first set",
                        message: "Create a tire set once and pick it each time you log a run.",
                        arrowEdge: .bottom,
                        width: 300
                    )
                    .zIndex(1)
            }
        ) {
            EmptyState(
                symbol: "scope",
                title: "No tire sets yet",
                message: "Add a set to log runs and see how each tire is wearing."
            )
            .padding(.top, 90)
            .padding(.horizontal, GL.pad)
        }
    }

    private var list: some View {
        GLScreen(title: "Tires", subtitle: subtitle, trailing: { TabHeaderButtons() }) {
            VStack(spacing: GL.s12) {
                ForEach(store.tireSets) { set in
                    NavigationLink(value: set.id) {
                        TireSetCard(set: set)
                    }
                    .buttonStyle(.plain)
                }
                TextLinkButton("Add a set", weight: .regular) { router.present(.addTireSet) }
                    .padding(.top, GL.s8)
            }
            .padding(.horizontal, GL.pad)
            .padding(.bottom, GL.s24)
        }
        .navigationDestination(for: UUID.self) { id in
            TireSetDetailView(setID: id)
        }
    }
}

private struct TireSetCard: View {
    @Environment(AppStore.self) private var store
    let set: TireSet

    private var eventCount: Int { store.events.filter { $0.setID == set.id }.count }

    private var statsLine: String {
        var parts = ["\(set.runCount) \(set.runCount == 1 ? "run" : "runs")"]
        if set.runCount > 0 || eventCount > 0 {
            parts.append("\(eventCount) \(eventCount == 1 ? "event" : "events")")
        }
        if store.tracksRotations == true, let d = set.lastRotated {
            parts.append("Rotated \(d.formatted(.dateTime.month(.abbreviated).day()))")
        }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        let dark = set.isInUse
        HStack(spacing: GL.s8) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(set.name)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(dark ? Color.white : Color.glTextPrimary)
                    if dark {
                        Text("In use")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color.glAccent)
                    }
                }
                Text(set.detailLine)
                    .font(.system(size: 14))
                    .foregroundStyle(dark ? Color.white.opacity(0.75) : Color.glTextSecondary)
                Text(statsLine)
                    .font(.system(size: 14))
                    .foregroundStyle(dark ? Color.white.opacity(0.75) : Color.glTextSecondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(dark ? Color.white.opacity(0.6) : Color.glTextSecondary.opacity(0.6))
        }
        .padding(GL.pad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            if dark {
                RoundedRectangle(cornerRadius: GL.cardRadius, style: .continuous).fill(GL.inkGradient)
            } else {
                RoundedRectangle(cornerRadius: GL.cardRadius, style: .continuous).fill(Color.glSurface)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

#Preview("Populated") {
    NavigationStack { TiresView() }
        .environment(AppStore.preview)
        .environment(Router())
}

#Preview("Empty") {
    NavigationStack { TiresView() }
        .environment(AppStore.previewEmpty)
        .environment(Router())
}
