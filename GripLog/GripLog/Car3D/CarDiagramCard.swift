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

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                CarSceneView(highlighted: highlighted, pattern: pattern)
                CarLabels(pattern: pattern)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 250)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Car diagram")
            .accessibilityValue(highlighted.isEmpty ? "" : "Highlighted: " + highlighted.map(\.name).sorted().joined(separator: ", "))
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
    }

    @ViewBuilder
    private func statusPill(_ text: String) -> some View {
        let label = HStack(spacing: 8) {
            Circle().fill(Color.glAccent).frame(width: 6, height: 6)
            Text(text)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.92))
                .lineLimit(2)
            Spacer(minLength: 0)
            if onStatusTap != nil {
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .padding(.horizontal, GL.s12)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.glPill.opacity(0.92), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        if let onStatusTap {
            Button(action: onStatusTap) { label }.buttonStyle(.plain)
        } else {
            label.accessibilityElement(children: .combine)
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
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.92))
                    if let dest = pattern?.mapping[p] {
                        Text("→ \(dest.short)")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.glAccent)
                    }
                }
                .offset(x: (isLeft ? -1 : 1) * 118, y: isFront ? -52 : 52)
            }
        }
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
                    .foregroundStyle(Color.glAccent)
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
