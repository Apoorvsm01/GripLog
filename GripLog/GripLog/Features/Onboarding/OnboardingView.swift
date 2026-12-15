import SwiftUI

/// Three swipeable intro pages shown on first launch (and replayable from Settings > Help).
/// `onFinish` is called by "Get Started" / "Skip"; when nil (default) the store marks onboarding complete.
struct OnboardingView: View {
    var onFinish: (() -> Void)?

    init(onFinish: (() -> Void)? = nil) {
        self.onFinish = onFinish
    }

    @Environment(AppStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var page = 0

    private struct Page: Identifiable {
        let id: Int
        let image: String
        let title: String
        let message: String
    }

    private let pages: [Page] = [
        Page(id: 0, image: "SplashLogRuns", title: "Log runs in seconds.",
             message: "Pick your tire set once, then log laps between heats with a couple of taps."),
        Page(id: 1, image: "SplashRotate", title: "Know when to rotate.",
             message: "See how many runs each set has done and get a nudge when a rotation is due."),
        Page(id: 2, image: "SplashTeam", title: "Race as a team.",
             message: "Share one set of tires with your drivers using a team code. Everyone sees the same log.")
    ]

    private var isLast: Bool { page == pages.count - 1 }

    private func finish() {
        if let onFinish { onFinish() } else { store.completeOnboarding() }
    }

    var body: some View {
        ZStack(alignment: .top) {
            Color.glBGGrouped.ignoresSafeArea()
            HeaderWash().ignoresSafeArea(edges: .top)

            TabView(selection: $page) {
                ForEach(pages) { p in
                    OnboardingPage(image: p.image, title: p.title, message: p.message,
                                   isActive: page == p.id, reduceMotion: reduceMotion)
                        .tag(p.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea(edges: .top)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                PageDots(count: pages.count, current: page)
                    .padding(.bottom, 24)
                PrimaryButton(isLast ? "Get Started" : "Next") {
                    if isLast {
                        finish()
                    } else {
                        withAnimation(reduceMotion ? nil : .smooth) { page += 1 }
                    }
                }
                TextLinkButton("Skip") { finish() }
                    .padding(.top, 8)
                    .opacity(isLast ? 0 : 1)
                    .disabled(isLast)
                    .accessibilityHidden(isLast)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 12)
        }
        .sensoryFeedback(.selection, trigger: page)
    }
}

private struct OnboardingPage: View {
    let image: String
    let title: String
    let message: String
    let isActive: Bool
    let reduceMotion: Bool

    @State private var appeared = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        GeometryReader { geo in
        ScrollView {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            Image(image)
                .resizable()
                .scaledToFit()
                .frame(width: typeSize.isAccessibilitySize ? 165 : 330,
                       height: typeSize.isAccessibilitySize ? 132 : 264)
                .accessibilityHidden(true)
                .scaleEffect(appeared || reduceMotion ? 1 : 0.92)
                .opacity(appeared || reduceMotion ? 1 : 0)
                .offset(y: appeared || reduceMotion ? 0 : 12)
            Spacer().frame(height: 36)
            Text(title)
                .font(.glLargeTitle)
                .foregroundStyle(Color.glTextPrimary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .font(.glRow)
                .foregroundStyle(Color.glTextSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 12)
                .padding(.horizontal, 32)
            Spacer(minLength: 0)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: geo.size.height)
        }
        .scrollBounceBehavior(.basedOnSize)
        }
        // One trigger for both first appearance and page changes, so the art can't be left hidden
        // when `onAppear` and `onChange(of: isActive)` fire in an unexpected order.
        .task(id: isActive) {
            if isActive { reveal() } else { appeared = false }
        }
    }

    private func reveal() {
        guard !reduceMotion else { appeared = true; return }
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.05)) { appeared = true }
    }
}

private struct PageDots: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<count, id: \.self) { i in
                Circle()
                    .fill(i == current ? Color.glAccentIcon : Color.glPageDotInactive)
                    .frame(width: 8, height: 8)
                    .scaleEffect(i == current ? 1.0 : 0.9)
            }
        }
        .glAnimation(.smooth(duration: 0.25), value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page \(current + 1) of \(count)")
    }
}

#Preview {
    OnboardingView()
        .environment(AppStore.previewEmpty)
        .environment(Router())
}

#Preview("Replay (onFinish)") {
    OnboardingView(onFinish: {})
        .environment(AppStore.preview)
        .environment(Router())
}
