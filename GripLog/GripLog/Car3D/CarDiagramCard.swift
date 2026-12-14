import SwiftUI

/// Dark rounded card showing the car with FL/FR/RL/RR labels and an optional bottom status pill.
/// - `status`: pill text (nil hides the pill). Use `store.statusLine`.
/// - `highlighted`: tires drawn in the accent colour (e.g. rotation due / selected).
/// - `pattern`: when set, each tire label also shows where that tire moves ("→ RL").
/// - `onStatusTap`: makes the pill a button (e.g. open Rotate tires).
/// The car itself is the SceneKit `CarSceneView`; the FL/FR/RL/RR labels are SwiftUI overlays.
struct CarDiagramCard: View {
    var status: String?
    var highlighted: Set<TirePosition> = []
    var pattern: RotationPattern?
    var onStatusTap: (() -> Void)?

    init(status: String? = nil, highlighted: Set<TirePosition> = [], pattern: RotationPattern? = nil,
         onStatusTap: (() -> Void)? = nil) {
        self.status = status
        self.highlighted = highlighted
        self.pattern = pattern
        self.onStatusTap = onStatusTap
    }

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                CarSceneView(highlighted: highlighted, pattern: pattern)
                    .accessibilityHidden(true)
                if !typeSize.isAccessibilitySize {
                    CarLabels(pattern: pattern)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 250)
            if typeSize.isAccessibilitySize {
                // Corner labels would collide with the car at accessibility sizes: list them under it instead.
                CarLegend(pattern: pattern)
                    .padding(.horizontal, GL.s16)
                    .padding(.bottom, GL.s12)
            }
            if let status {
                statusPill(status)
                    .padding(.horizontal, GL.s12)
                    .padding(.bottom, GL.s12)
            } else {
                Spacer().frame(height: GL.s12)
            }
        }
        .background(GL.inkGradient, in: RoundedRectangle(cornerRadius: GL.carCardRadius, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 12, y: 6)
        // The whole card is one element: the 3D scene is decorative, the label carries the information.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
        .modifier(StatusTapAccessibility(action: onStatusTap))
    }

    /// "Car diagram. Set 1, 0 runs, rotate every 9 runs. Rotation due on all tires. Pattern: ..."
    private var accessibilityDescription: String {
        var parts = ["Car diagram"]
        if let status, !status.isEmpty {
            parts.append(status.replacingOccurrences(of: " · ", with: ", "))
        }
        if !highlighted.isEmpty {
            let all = Set(TirePosition.allCases)
            let names = highlighted == all
                ? "all tires"
                : TirePosition.allCases.filter(highlighted.contains).map { $0.name.lowercased() }.joined(separator: ", ")
            let due = status?.localizedCaseInsensitiveContains("due") ?? false
            parts.append((due ? "Rotation due on " : "Highlighted tires: ") + names)
        }
        if let pattern {
            let moves = TirePosition.allCases.compactMap { p in
                pattern.mapping[p].map { "\(p.name) to \($0.name)" }
            }.joined(separator: ", ")
            parts.append("\(pattern.title) pattern: \(moves)")
        }
        return parts.joined(separator: ". ")
    }

    @ViewBuilder
    private func statusPill(_ text: String) -> some View {
        let label = HStack(spacing: 8) {
            Circle().fill(Color.glAccentOnDark).frame(width: 6, height: 6)
            Text(text)
                .font(.glStatLabel.weight(.medium))
                .foregroundStyle(.white.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.opacity)
                .animation(.easeInOut(duration: 0.25), value: text)
            Spacer(minLength: 0)
            if onStatusTap != nil {
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .padding(.horizontal, GL.s12)
        .padding(.vertical, 9)
        .frame(minHeight: onStatusTap != nil ? 44 : 0)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.glPill.opacity(0.92), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        if let onStatusTap {
            Button(action: onStatusTap) { label }.buttonStyle(.plain)
        } else {
            label
        }
    }
}

/// Makes the card activatable for VoiceOver when its status pill is a button.
private struct StatusTapAccessibility: ViewModifier {
    let action: (() -> Void)?
    @ViewBuilder func body(content: Content) -> some View {
        if let action {
            content
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Opens rotate tires")
                .accessibilityAction(.default, action)
        } else {
            content
        }
    }
}

/// FL/FR/RL/RR corner labels (with "→ RL" when a pattern is set), positioned beside the 3D tires.
private struct CarLabels: View {
    var pattern: RotationPattern?
    var body: some View {
        ZStack {
            ForEach(TirePosition.allCases) { p in
                let isFront = p == .fl || p == .fr
                let isLeft = p == .fl || p == .rl
                VStack(spacing: 1) {
                    Text(p.short)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.92))
                    if let dest = pattern?.mapping[p] {
                        Text("→ \(dest.short)")
                            .font(.glMicro)
                            .foregroundStyle(Color.glAccentOnDark)
                    }
                }
                .offset(x: (isLeft ? -1 : 1) * 118, y: isFront ? -52 : 52)
            }
        }
    }
}

/// Accessibility-size replacement for the corner labels: a 2x2 grid under the car.
private struct CarLegend: View {
    var pattern: RotationPattern?
    var body: some View {
        Grid(horizontalSpacing: GL.s16, verticalSpacing: GL.s4) {
            GridRow { entry(.fl); entry(.fr) }
            GridRow { entry(.rl); entry(.rr) }
        }
        .frame(maxWidth: .infinity)
    }

    private func entry(_ p: TirePosition) -> some View {
        HStack(spacing: GL.s4) {
            Text(p.short).font(.footnote.weight(.semibold)).foregroundStyle(.white.opacity(0.92))
            if let dest = pattern?.mapping[p] {
                Text("→ \(dest.short)").font(.glMicro).foregroundStyle(Color.glAccentOnDark)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 2D fallback car (kept for previews): translucent body, two window pills, four tire capsules and corner labels.
private struct Car2DView: View {
    var highlighted: Set<TirePosition>
    var pattern: RotationPattern?

    private let bodySize = CGSize(width: 88, height: 192)
    private let tireSize = CGSize(width: 21, height: 50)

    var body: some View {
        ZStack {
            // Body
            RoundedRectangle(cornerRadius: 44, style: .continuous)
                .fill(Color.white.opacity(0.12))
                .overlay(RoundedRectangle(cornerRadius: 44, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
                .frame(width: bodySize.width, height: bodySize.height)
            // Windows
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.black.opacity(0.22))
                .frame(width: 58, height: 29)
                .offset(y: -34)
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.black.opacity(0.22))
                .frame(width: 58, height: 21)
                .offset(y: 46)
            ForEach(TirePosition.allCases) { pos in
                tire(pos)
                label(pos)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Car diagram")
        .accessibilityValue(highlighted.isEmpty ? "" : "Highlighted: " + highlighted.map(\.name).sorted().joined(separator: ", "))
    }

    private func isFront(_ p: TirePosition) -> Bool { p == .fl || p == .fr }
    private func isLeft(_ p: TirePosition) -> Bool { p == .fl || p == .rl }

    private func tire(_ p: TirePosition) -> some View {
        Capsule()
            .fill(highlighted.contains(p) ? Color.glAccent : Color(white: 0.93))
            .frame(width: tireSize.width, height: tireSize.height)
            .shadow(color: highlighted.contains(p) ? Color.glAccent.opacity(0.6) : .clear, radius: 8)
            .offset(x: (isLeft(p) ? -1 : 1) * 56, y: isFront(p) ? -52 : 52)
    }

    private func label(_ p: TirePosition) -> some View {
        VStack(spacing: 1) {
            Text(p.short)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.92))
            if let dest = pattern?.mapping[p] {
                Text("→ \(dest.short)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.glAccentOnDark)
            }
        }
        .offset(x: (isLeft(p) ? -1 : 1) * 118, y: isFront(p) ? -52 : 52)
    }
}

#Preview("2D fallback") {
    ZStack { Car2DView(highlighted: [.fl], pattern: .cross) }
        .frame(height: 250)
        .background(GL.inkGradient)
}

#Preview("CarDiagramCard") {
    VStack(spacing: 16) {
        CarDiagramCard(status: "No tire set yet · add one to start")
        CarDiagramCard(status: "Rotation due for Set 1 · 12 runs", highlighted: [.rl, .rr], onStatusTap: {})
        CarDiagramCard(pattern: .cross)
    }
    .padding()
    .background(Color.glBGGrouped)
}
