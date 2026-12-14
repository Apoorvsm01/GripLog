import SwiftUI

/// Switches between onboarding, sign-in and the main tabs.
struct RootView: View {
    @Environment(AppStore.self) private var store

    private enum Stage { case onboarding, signIn, main }
    private var stage: Stage {
        if !store.hasSeenOnboarding { return .onboarding }
        if !store.isSignedIn { return .signIn }
        return .main
    }

    var body: some View {
        ZStack {
            switch stage {
            case .onboarding:
                OnboardingView().transition(.opacity.combined(with: .scale(scale: 1.03)))
            case .signIn:
                NavigationStack { SignInView() }
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
            case .main:
                MainTabView().transition(.opacity.combined(with: .scale(scale: 0.98)))
            }
        }
        .glAnimation(.smooth(duration: 0.4), value: stage)
    }
}

#Preview("Main") { RootView().environment(AppStore.preview) }
#Preview("Empty") { RootView().environment(AppStore.previewEmpty) }
