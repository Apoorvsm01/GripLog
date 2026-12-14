import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct EventsView: View {
    var body: some View {
        GLScreen(title: "Events", subtitle: "", trailing: { TabHeaderButtons() }) {
            Text("TODO: EventsView").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { EventsView() }
        .environment(AppStore.preview)
        .environment(Router())
}
