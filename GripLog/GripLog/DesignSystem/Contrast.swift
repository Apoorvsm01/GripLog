import SwiftUI
import UIKit

// MARK: - WCAG 2.1 contrast maths

/// WCAG 2.1 relative luminance and contrast ratio helpers (SC 1.4.3 text, SC 1.4.11 graphics).
enum Contrast {
    /// Relative luminance of an sRGB colour (components 0...1).
    static func luminance(red: Double, green: Double, blue: Double) -> Double {
        func lin(_ c: Double) -> Double { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * lin(red) + 0.7152 * lin(green) + 0.0722 * lin(blue)
    }

    /// sRGB components + alpha of a SwiftUI colour.
    static func components(_ color: Color) -> (r: Double, g: Double, b: Double, a: Double) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(r), Double(g), Double(b), Double(a))
    }

    /// Composites `fg` (with its own alpha) over an opaque `bg`.
    static func blend(_ fg: Color, over bg: Color) -> Color {
        let f = components(fg), b = components(bg)
        return Color(.sRGB,
                     red: f.r * f.a + b.r * (1 - f.a),
                     green: f.g * f.a + b.g * (1 - f.a),
                     blue: f.b * f.a + b.b * (1 - f.a))
    }

    /// WCAG contrast ratio (1...21) between two colours. `fg` is composited over `bg` when translucent.
    static func contrastRatio(_ fg: Color, _ bg: Color) -> Double {
        let solid = components(fg).a < 1 ? blend(fg, over: bg) : fg
        let f = components(solid), b = components(bg)
        let l1 = luminance(red: f.r, green: f.g, blue: f.b)
        let l2 = luminance(red: b.r, green: b.g, blue: b.b)
        return (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05)
    }
}

// MARK: - Audit

/// Every foreground / background token pair used in the app, with the WCAG 2.1 AA threshold it must meet.
enum ContrastAudit {
    struct Pair: Identifiable {
        let id = UUID()
        let name: String
        let fg: Color
        let bg: Color
        /// 4.5 for normal text, 3.0 for large text and graphics (SC 1.4.11).
        let minimum: Double
        var ratio: Double { Contrast.contrastRatio(fg, bg) }
        var passes: Bool { ratio >= minimum }
    }

    // Composite backgrounds.
    private static let tileOnWhite = Contrast.blend(.glAccentSoft, over: .glSurface)
    private static let tileOnGrouped = Contrast.blend(.glAccentSoft, over: .glBGGrouped)
    /// Wash colour where the darkest blobs overlap (pessimistic).
    private static let washBlob = Contrast.blend(Color(hex: 0xE9855A, opacity: 0.35),
                                                 over: Contrast.blend(Color(hex: 0xEE9A66, opacity: 0.55), over: .glWashTop))
    private static let pillOnInk = Contrast.blend(Color.glPill.opacity(0.92), over: .glInk)
    /// Pessimistic Liquid Glass backdrop for the Log laps dock: white 55% over the grouped background.
    private static let glassPessimistic = Contrast.blend(Color.white.opacity(0.55), over: .glBGGrouped)
    /// Rotation chip: accent-on-dark at 16% over ink.
    private static let chipOnInk = Contrast.blend(Color.glAccentOnDark.opacity(0.16), over: .glInk)
    /// Mini stat tile on the set card: white 8% over ink.
    private static let miniTileOnInk = Contrast.blend(Color.white.opacity(0.08), over: .glInk)
    /// Setup ring track.
    static let ringTrack = Color(hex: 0xECECF0)
    private static let teamPill = Contrast.blend(Color.black.opacity(0.12), over: .glTeamCardTop)

    static let pairs: [Pair] = [
        // Primary text
        Pair(name: "Primary text / white card", fg: .glTextPrimary, bg: .glSurface, minimum: 4.5),
        Pair(name: "Primary text / grouped bg", fg: .glTextPrimary, bg: .glBGGrouped, minimum: 4.5),
        Pair(name: "Primary text / wash top", fg: .glTextPrimary, bg: .glWashTop, minimum: 4.5),
        Pair(name: "Primary text / wash blob blend", fg: .glTextPrimary, bg: washBlob, minimum: 4.5),
        Pair(name: "Primary text / accent tile", fg: .glTextPrimary, bg: tileOnWhite, minimum: 4.5),
        // Secondary text
        Pair(name: "Secondary text / white card", fg: .glTextSecondary, bg: .glSurface, minimum: 4.5),
        Pair(name: "Secondary text / grouped bg", fg: .glTextSecondary, bg: .glBGGrouped, minimum: 4.5),
        Pair(name: "Secondary text / wash top", fg: .glTextSecondary, bg: .glWashTop, minimum: 4.5),
        Pair(name: "Subtitle on wash / wash top", fg: .glTextSecondaryOnWash, bg: .glWashTop, minimum: 4.5),
        Pair(name: "Subtitle on wash / wash mid", fg: .glTextSecondaryOnWash, bg: .glWashMid, minimum: 4.5),
        Pair(name: "Subtitle on wash / wash blob blend", fg: .glTextSecondaryOnWash, bg: washBlob, minimum: 4.5),
        // Links
        Pair(name: "Link / grouped bg", fg: .glLink, bg: .glBGGrouped, minimum: 4.5),
        Pair(name: "Link / white card", fg: .glLink, bg: .glSurface, minimum: 4.5),
        Pair(name: "Link / wash top", fg: .glLink, bg: .glWashTop, minimum: 4.5),
        Pair(name: "Link / accent tile (Add photo)", fg: .glLink, bg: tileOnGrouped, minimum: 4.5),
        Pair(name: "Header link on wash / wash top", fg: .glLinkOnWash, bg: .glWashTop, minimum: 4.5),
        Pair(name: "Header link on wash / wash blob blend", fg: .glLinkOnWash, bg: washBlob, minimum: 4.5),
        // Buttons
        Pair(name: "Primary button label / fill", fg: .glTextOnAccent, bg: .glButtonFill, minimum: 4.5),
        Pair(name: "Disabled button label / fill", fg: .glButtonLabelDisabled, bg: .glButtonFillDisabled, minimum: 4.5),
        Pair(name: "White / Apple button ink", fg: .white, bg: .glInk, minimum: 4.5),
        Pair(name: "White / avatar & delete fill", fg: .white, bg: .glAccentStrong, minimum: 4.5),
        Pair(name: "White / danger fill", fg: .white, bg: .glDanger, minimum: 4.5),
        // Placeholder, errors
        Pair(name: "Placeholder / white field", fg: .glPlaceholder, bg: .glSurface, minimum: 4.5),
        Pair(name: "Error text / grouped bg", fg: .glDanger, bg: .glBGGrouped, minimum: 4.5),
        Pair(name: "Error text / white card", fg: .glDanger, bg: .glSurface, minimum: 4.5),
        // Dark ink surfaces
        Pair(name: "White / ink", fg: .white, bg: .glInk, minimum: 4.5),
        Pair(name: "White 78% (tooltip msg) / ink", fg: .white.opacity(0.78), bg: .glInk, minimum: 4.5),
        Pair(name: "White 75% (set card detail) / ink top", fg: .white.opacity(0.75), bg: .glInkTop, minimum: 4.5),
        Pair(name: "White 92% (pill text) / status pill", fg: .white.opacity(0.92), bg: pillOnInk, minimum: 4.5),
        Pair(name: "Accent on dark / ink", fg: .glAccentOnDark, bg: .glInk, minimum: 4.5),
        Pair(name: "Accent on dark / ink top", fg: .glAccentOnDark, bg: .glInkTop, minimum: 4.5),
        Pair(name: "Accent on dark / ink bottom", fg: .glAccentOnDark, bg: .glInkBottom, minimum: 4.5),
        // Team code card
        Pair(name: "White / team card top", fg: .white, bg: .glTeamCardTop, minimum: 4.5),
        Pair(name: "White / team card bottom", fg: .white, bg: .glTeamCardBottom, minimum: 4.5),
        Pair(name: "White / share pill on team card", fg: .white, bg: teamPill, minimum: 4.5),
        Pair(name: "Secondary text / gray badge", fg: .glTextSecondary, bg: Contrast.blend(Color.black.opacity(0.06), over: .glSurface), minimum: 4.5),
        Pair(name: "Tab tint (accent icon) / grouped bg", fg: .glAccentIcon, bg: .glBGGrouped, minimum: 4.5),
        // Accent icon text on tinted surfaces
        Pair(name: "Accent icon text / accent tile (white)", fg: .glAccentIcon, bg: tileOnWhite, minimum: 4.5),
        // Graphics (SC 1.4.11, 3:1)
        Pair(name: "Accent icon / accent tile (white)", fg: .glAccentIcon, bg: tileOnWhite, minimum: 3),
        Pair(name: "Accent icon / accent tile (grouped)", fg: .glAccentIcon, bg: tileOnGrouped, minimum: 3),
        Pair(name: "Accent icon / white", fg: .glAccentIcon, bg: .glSurface, minimum: 3),
        Pair(name: "Accent icon / grouped bg", fg: .glAccentIcon, bg: .glBGGrouped, minimum: 3),
        Pair(name: "Accent (toggle, focus ring) / white", fg: .glAccent, bg: .glSurface, minimum: 3),
        Pair(name: "Accent (toggle, focus ring) / grouped bg", fg: .glAccent, bg: .glBGGrouped, minimum: 3),
        Pair(name: "Control border / white", fg: .glBorderStrong, bg: .glSurface, minimum: 3),
        Pair(name: "Control border / grouped bg", fg: .glBorderStrong, bg: .glBGGrouped, minimum: 3),
        Pair(name: "Chevron (secondary 75%) / white", fg: Color.glTextSecondary.opacity(0.75), bg: .glSurface, minimum: 3),
        Pair(name: "Chevron white 60% / ink", fg: .white.opacity(0.6), bg: .glInk, minimum: 3),
        Pair(name: "Accent on dark / ink (graphic)", fg: .glAccentOnDark, bg: .glInk, minimum: 3),
        Pair(name: "Page dot inactive / grouped bg", fg: .glPageDotInactive, bg: .glBGGrouped, minimum: 3),
        // Motion / success additions
        Pair(name: "Success border / white", fg: .glSuccess, bg: .glSurface, minimum: 3),
        Pair(name: "Success border / success tint", fg: .glSuccess, bg: .glSuccessTint, minimum: 3),
        Pair(name: "Primary text / success tint", fg: .glTextPrimary, bg: .glSuccessTint, minimum: 4.5),
        Pair(name: "Accent icon / laps minus tile", fg: .glAccentIcon, bg: .glTile, minimum: 3),
        Pair(name: "Accent icon text / laps minus tile", fg: .glAccentIcon, bg: .glTile, minimum: 4.5),
        Pair(name: "Laps plus glyph / button fill", fg: .glTextOnAccent, bg: .glButtonFill, minimum: 3),
        Pair(name: "Save check ink / save fill", fg: .glTextOnAccent, bg: .glButtonFill, minimum: 4.5),
        Pair(name: "White check / accent icon fill", fg: .white, bg: .glAccentIcon, minimum: 3),
        Pair(name: "Setup ring progress / ring track", fg: .glAccentIcon, bg: ringTrack, minimum: 3),
        // Log laps dock (glass) and tire set card
        Pair(name: "Dock caption (secondary) / glass pessimistic", fg: .glTextSecondary, bg: glassPessimistic, minimum: 4.5),
        Pair(name: "Dock event menu (link) / glass pessimistic", fg: .glLink, bg: glassPessimistic, minimum: 4.5),
        Pair(name: "Set card secondary (white 75%) / ink", fg: .white.opacity(0.75), bg: .glInk, minimum: 4.5),
        Pair(name: "In-use badge text / badge fill", fg: .glAccentOnDark, bg: .glPill, minimum: 4.5),
        Pair(name: "Rotation chip text / chip over ink", fg: .glAccentOnDark, bg: chipOnInk, minimum: 4.5),
        Pair(name: "White / mini stat tile", fg: .white, bg: miniTileOnInk, minimum: 4.5),
        Pair(name: "White 75% / mini stat tile", fg: .white.opacity(0.75), bg: miniTileOnInk, minimum: 4.5),
        Pair(name: "Latest bar (accent on dark) / ink", fg: .glAccentOnDark, bg: .glInk, minimum: 3),
        Pair(name: "Danger border / white", fg: .glDanger, bg: .glSurface, minimum: 3)
    ]

    /// Human-readable descriptions of failing pairs. Empty when every pair meets its threshold.
    static func failures() -> [String] {
        pairs.filter { !$0.passes }.map {
            "\($0.name): \(String(format: "%.2f", $0.ratio)):1 < \($0.minimum):1"
        }
    }
}

extension Color {
    /// Inactive onboarding page dot `#7C7C82` (3.7:1 on `#F2F2F7`).
    static let glPageDotInactive = Color(hex: 0x7C7C82)
}

#if DEBUG
#Preview("Contrast audit") {
    ScrollView {
        VStack(alignment: .leading, spacing: 6) {
            let failures = ContrastAudit.failures()
            Text(failures.isEmpty ? "All \(ContrastAudit.pairs.count) pairs PASS" : "\(failures.count) FAILURES")
                .font(.headline)
                .foregroundStyle(failures.isEmpty ? Color.green : Color.red)
            ForEach(ContrastAudit.pairs) { pair in
                HStack(spacing: 8) {
                    Text("Aa")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(pair.fg)
                        .frame(width: 44, height: 28)
                        .background(pair.bg, in: RoundedRectangle(cornerRadius: 6))
                    Text(pair.name).font(.caption).frame(maxWidth: .infinity, alignment: .leading)
                    Text(String(format: "%.2f", pair.ratio)).font(.caption.monospacedDigit())
                    Text("/\(pair.minimum == 3 ? "3.0" : "4.5")").font(.caption2).foregroundStyle(.secondary)
                    Text(pair.passes ? "PASS" : "FAIL")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(pair.passes ? Color.green : Color.red)
                }
            }
        }
        .padding()
    }
}
#endif
