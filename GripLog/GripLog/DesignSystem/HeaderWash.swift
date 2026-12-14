import SwiftUI

// MARK: - HeaderWash

/// The peach gradient with soft blurred blobs that sits behind every screen's header.
/// `GLScreen` sizes it from the measured header block; standalone callers get the 300pt default.
struct HeaderWash: View {
    var height: CGFloat = GL.headerWashHeight

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                stops: [
                    .init(color: .glWashTop, location: 0),
                    .init(color: .glWashMid, location: 0.55),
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
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .clipped()
        // Fade the whole wash (gradient and blobs) into the page so the blobs never
        // end on a hard clipped edge when the wash is sized to a short header.
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .black, location: 0),
                    .init(color: .black, location: 0.55),
                    .init(color: .clear, location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )
        )
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

// MARK: - Circle buttons

/// 44pt circular Liquid Glass button with an SF Symbol.
struct GLCircleButton: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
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
        .modifier(CircleBackground(reduceTransparency: reduceTransparency))
        .accessibilityLabel(accessibilityLabel.isEmpty ? Text(systemName) : Text(accessibilityLabel))
    }
}

/// Liquid Glass circle, or a solid white circle with a hairline when Reduce Transparency is on.
private struct CircleBackground: ViewModifier {
    let reduceTransparency: Bool
    @ViewBuilder func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(Color.white, in: Circle())
                .overlay(Circle().strokeBorder(Color.glBorderStrong, lineWidth: 1))
        } else {
            content.glassEffect(.regular.interactive(), in: .circle)
        }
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
                .font(.glRowStrong)
                .foregroundStyle(Color.glLinkOnWash)
                .frame(minWidth: GL.circleButton, minHeight: GL.circleButton)
                .padding(.horizontal, 4)
                .contentShape(Rectangle())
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

// MARK: - Keyboard awareness

private struct GLKeyboardVisibleKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    /// True while the software keyboard is up. Set by `GLScreen` for its content and bottom bar.
    var glKeyboardVisible: Bool {
        get { self[GLKeyboardVisibleKey.self] }
        set { self[GLKeyboardVisibleKey.self] = newValue }
    }
}

/// When a secondary bottom-bar action disappears: with any keyboard, or only at accessibility text sizes.
enum GLKeyboardCollapse { case always, accessibilitySizes }

private struct CollapseWithKeyboard: ViewModifier {
    @Environment(\.glKeyboardVisible) private var keyboardVisible
    @Environment(\.dynamicTypeSize) private var typeSize
    let mode: GLKeyboardCollapse
    @ViewBuilder func body(content: Content) -> some View {
        if keyboardVisible && (mode == .always || typeSize.isAccessibilitySize) {
            EmptyView()
        } else {
            content
        }
    }
}

extension View {
    /// Hides a secondary bottom-bar action (e.g. "Not now") while the keyboard is visible, to save room.
    func glCollapsesWithKeyboard(_ mode: GLKeyboardCollapse = .always) -> some View {
        modifier(CollapseWithKeyboard(mode: mode))
    }
}

private extension VerticalAlignment {
    private enum TitleMid: AlignmentID {
        static func defaultValue(in d: ViewDimensions) -> CGFloat { d[.top] }
    }
    /// Centre of the large title's first line (used to centre the trailing header buttons on it).
    static let glTitleMid = VerticalAlignment(TitleMid.self)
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
///
/// Header layout: with only `trailing:` (tab roots) the title shares a row with the trailing buttons; with a
/// `leading:` item (sheets, pushed screens) a compact 44pt control row sits above the title. The peach wash is
/// sized from the measured header block (min 200pt) and fades out 40pt below the subtitle.
/// The bottom bar has an opaque `glBGGrouped` background (with a short top fade) so scrolling content never shows through.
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

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var titleLineHeight: CGFloat = 41
    @State private var headerHeight: CGFloat = 0
    @State private var topInset: CGFloat = 0
    @State private var keyboardVisible = false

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

    /// Wash covers the status bar + header block + 40pt tail, never less than 200pt.
    private var washHeight: CGFloat {
        max(GL.headerWashMinHeight, topInset + headerHeight + GL.headerWashTail)
    }

    var body: some View {
        ZStack(alignment: .top) {
            Color.glBGGrouped.ignoresSafeArea()
            HeaderWash(height: washHeight).ignoresSafeArea(edges: .top)
            Group {
                // Fixed layouts still scroll at accessibility sizes so nothing clips.
                if scrolls || typeSize.isAccessibilitySize {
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
            // The inset sits on the scrolling content itself, so its content inset always clears the bar.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if hasBottom { bottomInset }
            }
        }
        .environment(\.glKeyboardVisible, keyboardVisible)
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { topInset = $0 }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            setKeyboard(true)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            setKeyboard(false)
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func setKeyboard(_ visible: Bool) {
        if reduceMotion { keyboardVisible = visible } else { withAnimation(.smooth(duration: 0.25)) { keyboardVisible = visible } }
    }

    /// Pinned bottom area: opaque background that runs into the home-indicator area, with a 16pt fade on top.
    private var bottomInset: some View {
        bottomBar
            .padding(.horizontal, GL.pad)
            .padding(.top, GL.s8)
            .padding(.bottom, GL.s8)
            .frame(maxWidth: .infinity)
            .background(alignment: .top) {
                ZStack(alignment: .top) {
                    Color.glBGGrouped.ignoresSafeArea(edges: .bottom)
                    LinearGradient(colors: [Color.glBGGrouped.opacity(0), Color.glBGGrouped],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: 16)
                        .offset(y: -16)
                        .allowsHitTesting(false)
                }
            }
    }

    private var column: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.horizontal, GL.pad)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headerHeight = $0 }

            content
                .padding(.horizontal, GL.pad)
                .padding(.top, GL.s16)
                .padding(.bottom, GL.s16)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Header

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.glLargeTitle)
                .tracking(-0.4)
                .foregroundStyle(Color.glTextPrimary)
                .fixedSize(horizontal: false, vertical: true)   // wrap, never truncate
                .accessibilityAddTraits(.isHeader)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.glSubtitle)
                    .foregroundStyle(Color.glTextSecondaryOnWash)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder private var header: some View {
        if hasTrailing && !hasLeading {
            // Tab root: title on the same row as the trailing buttons.
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: GL.s4) {
                    trailing.fixedSize().frame(maxWidth: .infinity, alignment: .trailing)
                    titleBlock
                }
                .padding(.top, GL.s8)
            } else {
                HStack(alignment: .glTitleMid, spacing: GL.s12) {
                    titleBlock
                        .layoutPriority(1)
                        .alignmentGuide(.glTitleMid) { _ in titleLineHeight / 2 }
                    Spacer(minLength: 0)
                    trailing
                        .fixedSize()
                        .alignmentGuide(.glTitleMid) { d in d.height / 2 }
                }
                .padding(.top, GL.s8)
            }
        } else if hasLeading || hasTrailing {
            // Sheet / pushed screen: compact 44pt control row, title 4pt below.
            VStack(alignment: .leading, spacing: GL.s4) {
                HStack(spacing: GL.s8) {
                    leading
                    Spacer(minLength: 0)
                    trailing
                }
                .frame(minHeight: GL.circleButton)
                titleBlock
            }
            .padding(.top, 6)
        } else {
            titleBlock.padding(.top, GL.s24)
        }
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
