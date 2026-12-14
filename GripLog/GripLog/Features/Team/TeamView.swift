import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct TeamView: View {
    var body: some View {
        GLScreen(title: "Team", subtitle: "", trailing: { TabHeaderButtons() }) {
            Text("TODO: TeamView").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { TeamView() }
        .environment(AppStore.preview)
        .environment(Router())
}
