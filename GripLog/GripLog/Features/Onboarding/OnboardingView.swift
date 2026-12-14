import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct OnboardingView: View {
    var body: some View {
        GLScreen(title: "Welcome to GripLog", subtitle: "Track tires, runs and rotations.") {
            Text("TODO: OnboardingView").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    OnboardingView()
        .environment(AppStore.preview)
        .environment(Router())
}
