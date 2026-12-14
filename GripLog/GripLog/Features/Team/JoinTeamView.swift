import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct JoinTeamView: View {
    var body: some View {
        GLScreen(title: "Join a team", subtitle: "", leading: { GLCloseButton() }) {
            Text("TODO: JoinTeamView").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { JoinTeamView() }
        .environment(AppStore.preview)
        .environment(Router())
}
