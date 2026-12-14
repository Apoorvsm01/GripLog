import SwiftUI

// MARK: - Colour tokens

extension Color {
    /// Build a colour from a 24-bit hex literal, e.g. `Color(hex: 0xE76011)`.
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    /// Brand orange `#E76011`.
    static let glAccent = Color(hex: 0xE76011)
    /// Accent at 12% — icon tile backgrounds.
    static let glAccentSoft = Color(hex: 0xE76011, opacity: 0.12)
    /// Primary button fill `#EB7B3A` (opaque, so contrast never depends on what is behind it).
    static let glButtonFill = Color(hex: 0xEB7B3A)
    /// Disabled primary button fill `#F3C9AE` (opaque) with `glButtonLabelDisabled` label.
    static let glButtonFillDisabled = Color(hex: 0xF3C9AE)
    /// Disabled primary button label `#5C3A26` (6.6:1 on the disabled fill).
    static let glButtonLabelDisabled = Color(hex: 0x5C3A26)
    /// Label colour on accent buttons (dark, not white) `#2B2F36`.
    static let glTextOnAccent = Color(hex: 0x2B2F36)
    /// Primary text `#1C1C1E`.
    static let glTextPrimary = Color(hex: 0x1C1C1E)
    /// Secondary text `#4A4E55` (4.85:1 on the darkest wash stop `#F4B98E`, 8.4:1 on white).
    static let glTextSecondary = Color(hex: 0x4A4E55)
    /// Secondary text on the header wash `#3B3F46` (>= 4.7:1 even where the darker blobs sit under it).
    static let glTextSecondaryOnWash = Color(hex: 0x3B3F46)
    /// Link / header text-button colour on the wash `#702A05` (>= 4.6:1 over the darkest blob blend).
    static let glLinkOnWash = Color(hex: 0x702A05)
    /// Wash gradient stops.
    static let glWashTop = Color(hex: 0xF4B98E)
    static let glWashMid = Color(hex: 0xF7D5BC)
    /// Strong accent for white text / fills `#C2410C` (5.2:1 with white).
    static let glAccentStrong = Color(hex: 0xC2410C)
    /// Placeholder text `#6E7178` (4.9:1 on white).
    static let glPlaceholder = Color(hex: 0x6E7178)
    /// Error / destructive text `#B3261E` (6.5:1 on white, 5.9:1 on `#F2F2F7`).
    static let glDanger = Color(hex: 0xB3261E)
    /// Accent for text on dark ink surfaces `#FF9A5C` ("Got it", "In use", "Undo", "→ RL").
    static let glAccentOnDark = Color(hex: 0xFF9A5C)
    /// Accent for icon glyphs / selected borders on light surfaces `#B5470C` (4.7:1 on the soft tile).
    static let glAccentIcon = Color(hex: 0xB5470C)
    /// Control boundary / unselected outline `#86898F` (3.1:1 on `#F2F2F7`).
    static let glBorderStrong = Color(hex: 0x86898F)
    /// Team code card gradient `#C2410C` -> `#9A3D0A` (white text passes AA).
    static let glTeamCardTop = glAccentStrong
    static let glTeamCardBottom = Color(hex: 0x9A3D0A)
    /// Card / row surface (white).
    static let glSurface = Color.white
    /// Screen background `#F2F2F7`.
    static let glBGGrouped = Color(hex: 0xF2F2F7)
    /// Dark ink `#2B2F36` (dark cards, tooltips, Apple button).
    static let glInk = Color(hex: 0x2B2F36)
    /// Dark card gradient start `#353A42`.
    static let glInkTop = Color(hex: 0x353A42)
    /// Dark card gradient end `#1F2227`.
    static let glInkBottom = Color(hex: 0x1F2227)
    /// Burnt orange link text `#8A3208` ("Skip", "Save", "Not now", "Sign out"): 4.8:1 on the wash, 7.4:1 on `#F2F2F7`.
    static let glLink = Color(hex: 0x8A3208)
    /// Tinted tile fill `#FCE7DB` (minus button of the laps counter); `glAccentIcon` glyphs on it are 4.5:1.
    static let glTile = Color(hex: 0xFCE7DB)
    /// Success border / glyph `#1E7A55` (5.3:1 on white, 4.7:1 on `glSuccessTint`).
    static let glSuccess = Color(hex: 0x1E7A55)
    /// Success fill `#E7F5EE` (`glTextPrimary` on it is 15:1).
    static let glSuccessTint = Color(hex: 0xE7F5EE)
    /// Hairline divider colour.
    static let glDivider = Color.black.opacity(0.08)
    /// Brownish translucent status-pill background on the dark car card.
    static let glPill = Color(hex: 0x5A3424)
}

// MARK: - Layout constants

/// Spacing / radius / size constants. Use these instead of magic numbers.
enum GL {
    static let pad: CGFloat = 16          // screen side padding
    static let s4: CGFloat = 4
    static let s8: CGFloat = 8
    static let s12: CGFloat = 12
    static let s16: CGFloat = 16
    static let s24: CGFloat = 24

    static let cardRadius: CGFloat = 20
    static let carCardRadius: CGFloat = 28
    static let tileRadius: CGFloat = 8
    static let buttonHeight: CGFloat = 50
    static let circleButton: CGFloat = 44
    static let iconTile: CGFloat = 28
    static let headerWashHeight: CGFloat = 300   // default for standalone HeaderWash (onboarding)
    static let headerWashMinHeight: CGFloat = 260
    static let headerWashTail: CGFloat = 130     // wash extends this far below the subtitle (fades out over the lower part)
    static let rowMinHeight: CGFloat = 52
}

// MARK: - Fonts

extension Font {
    // All fonts are Dynamic Type text styles so they scale with the user's text size (WCAG 1.4.4).
    /// Large title: `.largeTitle` bold (34 at the default size).
    static var glLargeTitle: Font { .largeTitle.bold() }
    /// Subtitle under large title: `.subheadline` (15).
    static var glSubtitle: Font { .subheadline }
    /// Row label / button label: `.body` (17).
    static var glRow: Font { .body }
    /// Row title that should read stronger: `.body` semibold.
    static var glRowStrong: Font { .body.weight(.semibold) }
    /// Row value (secondary colour): `.body`.
    static var glValue: Font { .body }
    /// Section caption: `.footnote` semibold (13) (use with `.textCase(.uppercase)`).
    static var glCaption: Font { .footnote.weight(.semibold) }
    /// Small footnote: `.footnote` (13).
    static var glFootnote: Font { .footnote }
    /// Row sub-label under a title: `.footnote` (13).
    static var glRowSub: Font { .footnote }
    /// Stat number: `.title2` bold (22).
    static var glStatNumber: Font { .title2.bold() }
    /// Stat label: `.caption` (12).
    static var glStatLabel: Font { .caption }
    /// Tooltip title: `.subheadline` semibold (15).
    static var glTipTitle: Font { .subheadline.weight(.semibold) }
    /// Tooltip message: `.footnote` (13).
    static var glTipMessage: Font { .footnote }
    /// Empty-state title: `.title3` semibold (20).
    static var glEmptyTitle: Font { .title3.weight(.semibold) }
    /// Text button / link label: `.subheadline` (15).
    static func glLinkLabel(_ weight: Font.Weight = .semibold) -> Font { .subheadline.weight(weight) }
    /// Small badge / pill text: `.caption` semibold (12).
    static var glBadge: Font { .caption.weight(.semibold) }
    /// Tiny label (corner labels, helper text): `.caption2` (11).
    static var glMicro: Font { .caption2.weight(.semibold) }
}

// MARK: - Haptics helper

enum GLHaptics {
    /// Light selection tick.
    @MainActor static func tap() { UISelectionFeedbackGenerator().selectionChanged() }
    /// Success notification haptic.
    @MainActor static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}

/// Accessibility helpers.
enum GLAccessibility {
    /// Posts a VoiceOver announcement (WCAG 4.1.3 status messages).
    @MainActor static func announce(_ message: String) {
        AccessibilityNotification.Announcement(message).post()
    }
}

private struct GLAnimationModifier<V: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let animation: Animation
    let value: V
    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : animation, value: value)
    }
}

extension View {
    /// `.animation(_:value:)` that is skipped when Reduce Motion is on.
    func glAnimation<V: Equatable>(_ animation: Animation = .smooth, value: V) -> some View {
        modifier(GLAnimationModifier(animation: animation, value: value))
    }

    /// Applies a white card background with the standard 20pt radius.
    func glCardBackground(radius: CGFloat = GL.cardRadius) -> some View {
        background(Color.glSurface, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

extension GL {
    /// Dark card gradient (`#353A42` → `#1F2227`) used by the car card and "in use" set cards.
    static var inkGradient: LinearGradient {
        LinearGradient(colors: [.glInkTop, .glInkBottom], startPoint: .top, endPoint: .bottom)
    }
    /// Team code card gradient (`#C2410C` -> `#9A3D0A`).
    static var teamCardGradient: LinearGradient {
        LinearGradient(colors: [.glTeamCardTop, .glTeamCardBottom], startPoint: .top, endPoint: .bottom)
    }
}
