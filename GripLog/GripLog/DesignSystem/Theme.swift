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
    /// Button fill: accent at ~0.83 over white (`#EB7B3A`-ish).
    static let glButtonFill = Color(hex: 0xE76011, opacity: 0.83)
    /// Label colour on accent buttons (dark, not white) `#2B2F36`.
    static let glTextOnAccent = Color(hex: 0x2B2F36)
    /// Primary text `#1C1C1E`.
    static let glTextPrimary = Color(hex: 0x1C1C1E)
    /// Secondary text `#5F636B`.
    static let glTextSecondary = Color(hex: 0x5F636B)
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
    /// Burnt orange link text `#C2410C` ("Skip", "Got it", "Not now", "Sign out").
    static let glLink = Color(hex: 0xC2410C)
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
    static let headerWashHeight: CGFloat = 300
    static let rowMinHeight: CGFloat = 52
}

// MARK: - Fonts

extension Font {
    /// Large title: 34 bold.
    static var glLargeTitle: Font { .system(size: 34, weight: .bold) }
    /// Subtitle under large title: 15 regular.
    static var glSubtitle: Font { .system(size: 15) }
    /// Row label / button label: 17 regular.
    static var glRow: Font { .system(size: 17) }
    /// Row title that should read stronger: 17 semibold.
    static var glRowStrong: Font { .system(size: 17, weight: .semibold) }
    /// Row value (secondary colour): 17 regular.
    static var glValue: Font { .system(size: 17) }
    /// Section caption: 13 semibold (use with `.textCase(.uppercase)`).
    static var glCaption: Font { .system(size: 13, weight: .semibold) }
    /// Small footnote: 13 regular.
    static var glFootnote: Font { .system(size: 13) }
    /// Row sub-label under a title: 13 regular.
    static var glRowSub: Font { .system(size: 13) }
    /// Stat number: 22 bold.
    static var glStatNumber: Font { .system(size: 22, weight: .bold) }
    /// Stat label: 12 regular.
    static var glStatLabel: Font { .system(size: 12) }
    /// Tooltip title: 15 semibold.
    static var glTipTitle: Font { .system(size: 15, weight: .semibold) }
    /// Tooltip message: 13.
    static var glTipMessage: Font { .system(size: 13) }
    /// Empty-state title: 20 semibold.
    static var glEmptyTitle: Font { .system(size: 20, weight: .semibold) }
}

// MARK: - Haptics helper

enum GLHaptics {
    /// Light selection tick.
    @MainActor static func tap() { UISelectionFeedbackGenerator().selectionChanged() }
    /// Success notification haptic.
    @MainActor static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}

extension View {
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
}
