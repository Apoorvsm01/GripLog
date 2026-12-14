import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct AddTireSetFlow: View {
    var body: some View {
        GLScreen(title: "Add your first set", subtitle: "", leading: { GLCloseButton() }) {
            Text("TODO: AddTireSetFlow").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { AddTireSetFlow() }
        .environment(AppStore.preview)
        .environment(Router())
}
