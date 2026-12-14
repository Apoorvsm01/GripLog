import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct CreateAccountView: View {
    var body: some View {
        GLScreen(title: "Create account", subtitle: "", leading: { GLCloseButton() }) {
            Text("TODO: CreateAccountView").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { CreateAccountView() }
        .environment(AppStore.preview)
        .environment(Router())
}
