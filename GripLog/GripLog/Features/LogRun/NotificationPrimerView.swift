import SwiftUI
import UserNotifications

/// Shown after the first saved run: a dimmed full-screen sheet with a card explaining why notifications help.
struct NotificationPrimerView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        GLScreen(
            title: "Stay on top of your tires",
            subtitle: "We only notify you about things you need to act on.",
            leading: { GLCloseButton() },
            bottomBar: {
                VStack(spacing: GL.s4) {
                    PrimaryButton("Turn on notifications") { turnOn() }
                    TextLinkButton("Not now") { finish() }
                        .frame(minHeight: 44)
                }
            }
        ) {
            GroupedCard(dividerInset: 56) {
                ReasonRow(symbol: "bell", title: "Rotation due", message: "When a tire is due for a rotation")
                ReasonRow(symbol: "flag", title: "Teammate logged a run", message: "So your counts stay accurate")
                ReasonRow(symbol: "calendar", title: "Event day", message: "A reminder to log your runs")
            }
        }
        // Dimmed look from the design: a scrim over the wash, behind the content.
        .overlay { Color.black.opacity(0.22).ignoresSafeArea().allowsHitTesting(false) }
        .interactiveDismissDisabled()
    }

    private func turnOn() {
        Task {
            _ = try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .badge, .sound])
            finish()
        }
    }

    private func finish() {
        store.markAskedNotifications()
        dismiss()
    }
}

private struct ReasonRow: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        HStack(spacing: GL.s12) {
            IconTile(symbol)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.glRow).foregroundStyle(Color.glTextPrimary)
                Text(message).font(.glRowSub).foregroundStyle(Color.glTextSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, GL.s12)
        .padding(.vertical, GL.s8)
        .frame(minHeight: GL.rowMinHeight)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack { NotificationPrimerView() }
        .environment(AppStore.preview)
        .environment(Router())
}
