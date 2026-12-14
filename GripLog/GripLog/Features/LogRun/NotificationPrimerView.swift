import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct NotificationPrimerView: View {
    var body: some View {
        GLScreen(title: "Stay on top of your tires", subtitle: "", leading: { GLCloseButton() }) {
            Text("TODO: NotificationPrimerView").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { NotificationPrimerView() }
        .environment(AppStore.preview)
        .environment(Router())
}
