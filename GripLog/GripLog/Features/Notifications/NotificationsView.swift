import SwiftUI

struct NotificationsView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        GLScreen(title: "Notifications", leading: { GLCloseButton() }) {
            if store.notifications.isEmpty {
                EmptyState(symbol: "bell", title: "You're all caught up",
                           message: "Rotation reminders, teammate runs and event days show up here.")
                    .padding(.top, GL.s24)
            } else {
                GroupedCard(dividerInset: 56) {
                    ForEach(Array(store.notifications.sorted { $0.date > $1.date }.enumerated()), id: \.element.id) { index, n in
                        HStack(spacing: GL.s12) {
                            IconTile(n.symbol)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(n.title).font(.glRow).foregroundStyle(Color.glTextPrimary)
                                Text(n.subtitle).font(.glRowSub).foregroundStyle(Color.glTextSecondary)
                            }
                            Spacer(minLength: GL.s8)
                            Text(n.timeText()).font(.glFootnote).foregroundStyle(Color.glTextSecondary)
                        }
                        .padding(.horizontal, GL.s12)
                        .padding(.vertical, GL.s8)
                        .frame(minHeight: GL.rowMinHeight)
                        .accessibilityElement(children: .combine)
                        .glStaggeredEntrance(index: index, isActive: GLEntranceSession.shouldPlay("notifications"))
                        .transition(.glRowInsertion)
                    }
                }
            }
        }
        .glEntranceCompletes("notifications")
    }
}

#Preview {
    NavigationStack { NotificationsView() }
        .environment(AppStore.preview)
        .environment(Router())
}

#Preview("Empty") {
    let store = AppStore(persistence: nil)
    store.notifications = []
    return NavigationStack { NotificationsView() }
        .environment(store)
        .environment(Router())
}
