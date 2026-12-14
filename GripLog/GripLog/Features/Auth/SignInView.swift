import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct SignInView: View {
    var body: some View {
        GLScreen(title: "Welcome back", subtitle: "Sign in to see your team's tires.") {
            Text("TODO: SignInView").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { SignInView() }
        .environment(AppStore.preview)
        .environment(Router())
}
