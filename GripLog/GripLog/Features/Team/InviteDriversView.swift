import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct InviteDriversView: View {
    var body: some View {
        GLScreen(title: "Invite your drivers", subtitle: "", leading: { GLCloseButton() }) {
            Text("TODO: InviteDriversView").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { InviteDriversView() }
        .environment(AppStore.preview)
        .environment(Router())
}
