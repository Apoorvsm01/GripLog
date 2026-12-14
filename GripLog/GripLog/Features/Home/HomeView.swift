import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct HomeView: View {
    var body: some View {
        GLScreen(title: "Home", subtitle: "Welcome to GripLog", trailing: { TabHeaderButtons() }) {
            Text("TODO: HomeView").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { HomeView() }
        .environment(AppStore.preview)
        .environment(Router())
}
