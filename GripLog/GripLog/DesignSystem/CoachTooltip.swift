import SwiftUI

/// Dark tooltip bubble with a pointer arrow.
/// `arrowEdge == .top` draws the arrow on the top edge (bubble sits below its target);
/// `.bottom` draws it on the bottom edge (bubble sits above its target).
/// `arrowOffset` moves the arrow horizontally from the bubble's centre (positive = right).
struct CoachTooltip: View {
    let title: String
    let message: String
    var arrowEdge: Edge = .top
    var arrowOffset: CGFloat = 0
    let onGotIt: () -> Void

    init(title: String, message: String, arrowEdge: Edge = .top, arrowOffset: CGFloat = 0, onGotIt: @escaping () -> Void) {
        self.title = title; self.message = message
        self.arrowEdge = (arrowEdge == .bottom) ? .bottom : .top
        self.arrowOffset = arrowOffset; self.onGotIt = onGotIt
    }

    private let arrowSize = CGSize(width: 18, height: 9)

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.glTipTitle).foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            Text(message).font(.glTipMessage).foregroundStyle(.white.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button(action: onGotIt) {
                    Text("Got it").font(.glLinkLabel()).foregroundStyle(Color.glAccentOnDark)
                        .padding(.leading, 12)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, GL.s16)
        .padding(.top, GL.s12)
        .padding(.bottom, 0)
        .background(Color.glInk, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(alignment: arrowEdge == .top ? .top : .bottom) {
            GeometryReader { geo in
                Triangle(pointingUp: arrowEdge == .top)
                    .fill(Color.glInk)
                    .frame(width: arrowSize.width, height: arrowSize.height)
                    .position(x: geo.size.width / 2 + arrowOffset,
                              y: arrowEdge == .top ? -arrowSize.height / 2 + 0.5 : geo.size.height + arrowSize.height / 2 - 0.5)
            }
        }
        .shadow(color: .black.opacity(0.18), radius: 12, y: 4)
        .accessibilityElement(children: .contain)
    }
}

private struct Triangle: Shape {
    var pointingUp: Bool
    func path(in rect: CGRect) -> Path {
        var p = Path()
        if pointingUp {
            p.move(to: CGPoint(x: rect.midX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        } else {
            p.move(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        }
        p.closeSubpath()
        return p
    }
}

// MARK: - Modifier

private struct CoachTipModifier: ViewModifier {
    @Environment(AppStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let id: String
    let title: String
    let message: String
    let arrowEdge: Edge
    let arrowOffset: CGFloat
    let width: CGFloat
    let isActive: Bool
    let onDismiss: (() -> Void)?

    private var showing: Bool { isActive && !store.isTipSeen(id) }

    func body(content: Content) -> some View {
        content
            .overlay(alignment: arrowEdge == .top ? .bottom : .top) {
                // The alignment guide must sit on a view that always exists; on a
                // conditional child SwiftUI ignores it and the bubble covers the host.
                ZStack {
                    if showing {
                        CoachTooltip(title: title, message: message, arrowEdge: arrowEdge, arrowOffset: arrowOffset) {
                            withAnimation(reduceMotion ? nil : .smooth) { store.markTipSeen(id) }
                            onDismiss?()
                        }
                        .frame(width: width)
                        .transition(.scale(scale: 0.92, anchor: arrowEdge == .top ? .top : .bottom).combined(with: .opacity))
                    }
                }
                // Place the bubble just outside the host view.
                .alignmentGuide(arrowEdge == .top ? .bottom : .top) { d in
                    arrowEdge == .top ? d[.top] - 10 : d[.bottom] + 10
                }
                .zIndex(100)
            }
            .zIndex(showing ? 100 : 0)
            .glAnimation(.smooth, value: showing)
    }
}

extension View {
    /// Shows a coach tooltip anchored to this view until the user taps "Got it" (marks `id` seen in `AppStore`).
    /// `arrowEdge: .top` puts the bubble below the view, `.bottom` above it. Requires `AppStore` in the environment.
    /// `isActive` lets you sequence tips; `arrowOffset` shifts the arrow from the bubble centre; `width` is the bubble width.
    func coachTip(
        id: String,
        title: String,
        message: String,
        arrowEdge: Edge = .top,
        arrowOffset: CGFloat = 0,
        width: CGFloat = 300,
        isActive: Bool = true,
        onDismiss: (() -> Void)? = nil
    ) -> some View {
        modifier(CoachTipModifier(id: id, title: title, message: message, arrowEdge: arrowEdge,
                                  arrowOffset: arrowOffset, width: width, isActive: isActive, onDismiss: onDismiss))
    }
}

#Preview("CoachTip") {
    VStack(spacing: 120) {
        PrimaryButton("Add tire set") {}
            .coachTip(id: "preview.tip", title: "Add your tire set",
                      message: "Start with your tires so every run is logged to the right set.")
    }
    .padding()
    .environment(AppStore.previewEmpty)
}
