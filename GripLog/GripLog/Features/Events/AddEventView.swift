import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct AddEventView: View {
    var body: some View {
        GLScreen(title: "New event", subtitle: "", leading: { GLCloseButton() }) {
            Text("TODO: AddEventView").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { AddEventView() }
        .environment(AppStore.preview)
        .environment(Router())
}
