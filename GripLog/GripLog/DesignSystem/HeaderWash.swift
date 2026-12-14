import SwiftUI

// MARK: - HeaderWash

/// The 300pt peach gradient with soft blurred blobs that sits behind every screen's header.
/// Normally you don't use this directly; `GLScreen` draws it for you.
struct HeaderWash: View {
    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                stops: [
                    .init(color: Color(hex: 0xF4B98E), location: 0),
                    .init(color: Color(hex: 0xF7D5BC), location: 0.55),
                    .init(color: .glBGGrouped, location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )
            // Soft blobs
            Circle()
                .fill(Color(hex: 0xEE9A66, opacity: 0.55))
                .frame(width: 220, height: 220)
                .blur(radius: 50)
                .offset(x: -130, y: -40)
            Circle()
                .fill(Color(hex: 0xFFD9BF, opacity: 0.8))
                .frame(width: 200, height: 200)
                .blur(radius: 48)
                .offset(x: 140, y: 60)
            Circle()
                .fill(Color(hex: 0xE9855A, opacity: 0.35))
                .frame(width: 160, height: 160)
                .blur(radius: 44)
                .offset(x: 90, y: -70)
        }
        .frame(height: GL.headerWashHeight)
        .frame(maxWidth: .infinity)
        .clipped()
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

// MARK: - Circle buttons

/// 44pt circular Liquid Glass button with an SF Symbol.
struct GLCircleButton: View {
    let systemName: String
    var accessibilityLabel: String = ""
    let action: () -> Void

    init(systemName: String, accessibilityLabel: String = "", action: @escaping () -> Void) {
        self.systemName = systemName
        self.accessibilityLabel = accessibilityLabel
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.glTextPrimary)
                .frame(width: GL.circleButton, height: GL.circleButton)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel(accessibilityLabel.isEmpty ? Text(systemName) : Text(accessibilityLabel))
    }
}

/// Leading back chevron that calls `dismiss` (works for pushed screens and sheets).
struct GLBackButton: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        GLCircleButton(systemName: "chevron.left", accessibilityLabel: "Back") { dismiss() }
    }
}

/// Leading close (x) button that calls `dismiss`.
struct GLCloseButton: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        GLCircleButton(systemName: "xmark", accessibilityLabel: "Close") { dismiss() }
    }
}

/// Trailing text action in the header ("Skip", "Save"), burnt-orange semibold.
struct GLHeaderTextButton: View {
    let title: String
    var isEnabled: Bool = true
    let action: () -> Void
    init(_ title: String, isEnabled: Bool = true, action: @escaping () -> Void) {
        self.title = title; self.isEnabled = isEnabled; self.action = action
    }
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.glLink)
                .frame(minHeight: GL.circleButton)
                .padding(.horizontal, 4)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.4)
    }
}

/// Bell + gear glass buttons used as `trailing:` on every tab root. Sets the router's global sheet.
struct TabHeaderButtons: View {
    @Environment(Router.self) private var router
    var body: some View {
        HStack(spacing: 8) {
            GLCircleButton(systemName: "bell", accessibilityLabel: "Notifications") {
                router.sheet = .notifications
            }
            GLCircleButton(systemName: "gearshape", accessibilityLabel: "Settings") {
                router.sheet = .settings
            }
        }
    }
}

// MARK: - GLScreen

/// Standard screen container: grouped background, peach header wash, large title + subtitle, optional
/// leading/trailing header items, scrolling (or fixed) content and a pinned bottom CTA area.
///
/// ```swift
/// GLScreen(title: "Tires", subtitle: "Mustang Racing", trailing: { TabHeaderButtons() },
///          bottomBar: { PrimaryButton("Add tire set") { } }) {
///     GroupedCard { ... }
/// }
/// ```
/// The navigation bar is hidden; use `GLBackButton()` / `GLCloseButton()` as `leading:` for pushed screens and sheets.
struct GLScreen<Leading: View, Trailing: View, BottomBar: View, Content: View>: View {
    let title: String
    let subtitle: String?
    let scrolls: Bool
    let leading: Leading
    let trailing: Trailing
    let bottomBar: BottomBar
    let content: Content

    private let hasLeading: Bool
    private let hasTrailing: Bool
    private let hasBottom: Bool

    init(
        title: String,
        subtitle: String? = nil,
        scrolls: Bool = true,
        @ViewBuilder leading: () -> Leading = { EmptyView() },
        @ViewBuilder trailing: () -> Trailing = { EmptyView() },
        @ViewBuilder bottomBar: () -> BottomBar = { EmptyView() },
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.scrolls = scrolls
        self.leading = leading()
        self.trailing = trailing()
        self.bottomBar = bottomBar()
        self.content = content()
        self.hasLeading = Leading.self != EmptyView.self
        self.hasTrailing = Trailing.self != EmptyView.self
        self.hasBottom = BottomBar.self != EmptyView.self
    }

    var body: some View {
        ZStack(alignment: .top) {
            Color.glBGGrouped.ignoresSafeArea()
            HeaderWash().ignoresSafeArea(edges: .top)
            Group {
                if scrolls {
                    ScrollView {
                        column
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollDismissesKeyboard(.interactively)
                } else {
                    column
                        .frame(maxHeight: .infinity, alignment: .top)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if hasBottom {
                bottomBar
                    .padding(.horizontal, GL.pad)
                    .padding(.top, GL.s8)
                    .padding(.bottom, GL.s8)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var column: some View {
        VStack(alignment: .leading, spacing: 0) {
            if hasLeading || hasTrailing {
                HStack(spacing: 8) {
                    leading
                    Spacer(minLength: 0)
                    trailing
                }
                .frame(minHeight: GL.circleButton)
                .padding(.horizontal, GL.pad)
                .padding(.top, GL.s8)
            } else {
                Color.clear.frame(height: GL.s24)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.glLargeTitle)
                    .tracking(-0.4)
                    .foregroundStyle(Color.glTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.glSubtitle)
                        .foregroundStyle(Color.glTextSecondary)
                }
            }
            .padding(.horizontal, GL.pad)
            .padding(.top, GL.s12)
            .padding(.bottom, GL.s16)

            content
                .padding(.horizontal, GL.pad)
                .padding(.bottom, GL.s16)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("GLScreen") {
    GLScreen(
        title: "Tires",
        subtitle: "Mustang Racing · 2 sets",
        trailing: { TabHeaderButtons() },
        bottomBar: { PrimaryButton("Add tire set") {} }
    ) {
        GroupedCard {
            FormRow(icon: "tag", label: "Brand", value: "Falken")
            FormRow(icon: "tag", label: "Model", value: "RT660")
        }
    }
    .environment(Router())
    .environment(AppStore.preview)
}
