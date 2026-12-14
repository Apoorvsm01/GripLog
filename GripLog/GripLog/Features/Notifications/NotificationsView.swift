import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct NotificationsView: View {
    var body: some View {
        GLScreen(title: "Notifications", subtitle: "", leading: { GLCloseButton() }) {
            Text("TODO: NotificationsView").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { NotificationsView() }
        .environment(AppStore.preview)
        .environment(Router())
}
