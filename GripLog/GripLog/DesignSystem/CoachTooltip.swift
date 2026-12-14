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
    /// Opacity of the text and button only (the bubble itself stays opaque); used to fade the content in after the bubble grows.
    var contentOpacity: Double = 1
    let onGotIt: () -> Void

    init(title: String, message: String, arrowEdge: Edge = .top, arrowOffset: CGFloat = 0,
         contentOpacity: Double = 1, onGotIt: @escaping () -> Void) {
        self.title = title; self.message = message
        self.arrowEdge = (arrowEdge == .bottom) ? .bottom : .top
        self.arrowOffset = arrowOffset; self.contentOpacity = contentOpacity; self.onGotIt = onGotIt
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
        .opacity(contentOpacity)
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

// MARK: - Animated bubble

/// A `CoachTooltip` that grows out of its arrow tip when `isPresented` becomes true and shrinks back into it when it
/// becomes false (spring 0.45 / 0.72 in, ease-in 0.22 s out). The text fades in 0.12 s after the bubble starts growing.
/// Reduce Motion: opacity only. It waits `CoachTipGate` (~0.45 s after the previous tip was dismissed) before showing.
/// `revealed` mirrors the visible state so a host can fade a highlight ring in step with the bubble.
struct CoachBubble: View {
    let isPresented: Bool
    let title: String
    let message: String
    var arrowEdge: Edge = .top
    var arrowOffset: CGFloat = 0
    var width: CGFloat = 300
    var revealed: Binding<Bool>?
    let onGotIt: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var mounted = false
    @State private var shown = false
    @State private var textShown = false

    /// The arrow tip as a unit point of the bubble: the scale anchor.
    private var anchor: UnitPoint {
        UnitPoint(x: min(1, max(0, 0.5 + arrowOffset / width)), y: arrowEdge == .top ? 0 : 1)
    }

    var body: some View {
        ZStack {
            if mounted {
                CoachTooltip(title: title, message: message, arrowEdge: arrowEdge, arrowOffset: arrowOffset,
                             contentOpacity: textShown ? 1 : 0, onGotIt: onGotIt)
                    .frame(width: width)
                    .scaleEffect(reduceMotion || shown ? 1 : 0.4, anchor: anchor)
                    .opacity(shown ? 1 : 0)
                    .allowsHitTesting(shown)
                    .accessibilityHidden(!shown)
            }
        }
        .task(id: isPresented) { await run() }
    }

    private func run() async {
        if isPresented {
            let wait = CoachTipGate.remainingWait()
            if wait > 0 {
                try? await Task.sleep(for: .seconds(wait))
                if Task.isCancelled { return }
            }
            mounted = true
            try? await Task.sleep(for: .milliseconds(30)) // let the collapsed state render once
            if Task.isCancelled { return }
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.45, dampingFraction: 0.72)) {
                shown = true
                revealed?.wrappedValue = true
            }
            try? await Task.sleep(for: .milliseconds(120))
            if Task.isCancelled { return }
            withAnimation(.easeOut(duration: 0.2)) { textShown = true }
        } else if mounted {
            withAnimation(.easeIn(duration: 0.22)) {
                shown = false
                textShown = false
                revealed?.wrappedValue = false
            }
            try? await Task.sleep(for: .milliseconds(240))
            if !Task.isCancelled { mounted = false }
        }
    }
}

// MARK: - Modifier

private struct CoachTipModifier: ViewModifier {
    @Environment(AppStore.self) private var store
    let id: String
    let title: String
    let message: String
    let arrowEdge: Edge
    let arrowOffset: CGFloat
    let width: CGFloat
    let isActive: Bool
    let highlight: AnyShape
    let onDismiss: (() -> Void)?
    @State private var revealed = false

    private var showing: Bool { isActive && !store.isTipSeen(id) }

    func body(content: Content) -> some View {
        content
            .overlay {
                // Faint ring around the host while its tip is up.
                highlight
                    .stroke(Color.glButtonFill.opacity(0.35), lineWidth: 4)
                    .padding(-2)
                    .opacity(revealed ? 1 : 0)
                    .animation(.easeInOut(duration: 0.25), value: revealed)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .overlay(alignment: arrowEdge == .top ? .bottom : .top) {
                // The alignment guide must sit on a view that always exists; on a
                // conditional child SwiftUI ignores it and the bubble covers the host.
                CoachBubble(isPresented: showing, title: title, message: message, arrowEdge: arrowEdge,
                            arrowOffset: arrowOffset, width: width, revealed: $revealed) {
                    CoachTipGate.noteDismissal()
                    store.markTipSeen(id)
                    onDismiss?()
                }
                // Place the bubble just outside the host view.
                .alignmentGuide(arrowEdge == .top ? .bottom : .top) { d in
                    arrowEdge == .top ? d[.top] - 10 : d[.bottom] + 10
                }
                .zIndex(100)
            }
            .zIndex(showing || revealed ? 100 : 0)
    }
}

extension View {
    /// Shows a coach tooltip anchored to this view until the user taps "Got it" (marks `id` seen in `AppStore`).
    /// `arrowEdge: .top` puts the bubble below the view, `.bottom` above it. Requires `AppStore` in the environment.
    /// `isActive` lets you sequence tips; `arrowOffset` shifts the arrow from the bubble centre; `width` is the bubble width.
    /// `highlight` is the shape of the faint orange ring drawn around this view while the tip is shown
    /// (`Capsule()` by default; pass `Circle()` for circle buttons).
    func coachTip(
        id: String,
        title: String,
        message: String,
        arrowEdge: Edge = .top,
        arrowOffset: CGFloat = 0,
        width: CGFloat = 300,
        isActive: Bool = true,
        highlight: some Shape = Capsule(),
        onDismiss: (() -> Void)? = nil
    ) -> some View {
        modifier(CoachTipModifier(id: id, title: title, message: message, arrowEdge: arrowEdge,
                                  arrowOffset: arrowOffset, width: width, isActive: isActive,
                                  highlight: AnyShape(highlight), onDismiss: onDismiss))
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
