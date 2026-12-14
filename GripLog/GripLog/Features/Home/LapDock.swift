import SwiftUI

// MARK: - Log laps dock

/// Pinned "Log laps" dock for Home: caption + event menu, the laps counter and a full-width "Log run" button on a
/// Liquid Glass container (solid white + hairline with Reduce Transparency). Logging writes to the store at once and
/// plays `SaveCelebration` inside the dock, then fades back to the counter (laps keep their last value).
struct LapDock: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @State private var laps = 1
    @State private var eventChoice: String?
    @State private var saving: Bool
    @State private var savedLaps = 12
    @State private var buttonCentre: CGPoint = CGPoint(x: 180, y: 140)
    private let isDemo: Bool

    private static let radius: CGFloat = 30

    /// `celebrating: true` freezes the celebration on screen (previews).
    init(celebrating: Bool = false) {
        _saving = State(initialValue: celebrating)
        isDemo = celebrating
    }

    private var hasRuns: Bool { !store.runs.isEmpty }

    private var eventOptions: [String] {
        var names: [String] = []
        for e in store.upcomingEvents + store.pastEvents where !names.contains(e.name) { names.append(e.name) }
        return names.isEmpty ? ["No event"] : names
    }
    private var event: String { eventChoice ?? store.currentEvent?.name ?? "No event" }

    var body: some View {
        VStack(spacing: GL.s8) {
            headerRow
            LapsCounter(laps: $laps)
            PrimaryButton("Log run", action: logRun)
                .onGeometryChange(for: CGPoint.self) { proxy in
                    let f = proxy.frame(in: .named("lapDock"))
                    return CGPoint(x: f.midX, y: f.midY)
                } action: { buttonCentre = $0 }
                .coachTip(id: TipID.logRun, title: "Log your first run",
                          message: "Tap here after each heat. It takes a couple of taps.",
                          arrowEdge: .bottom, width: 280, isActive: !hasRuns && !isDemo)
        }
        .padding(GL.s12)
        .coordinateSpace(name: "lapDock")
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Log laps")
        .accessibilityHidden(false)
        .allowsHitTesting(!saving)
        .modifier(DockBackground(reduceTransparency: reduceTransparency, radius: Self.radius))
        .overlay {
            if saving {
                SaveCelebration(laps: savedLaps, origin: buttonCentre)
                    .clipShape(RoundedRectangle(cornerRadius: Self.radius, style: .continuous))
                    .transition(.asymmetric(insertion: .identity, removal: .opacity))
            }
        }
        .padding(.horizontal, 10)
        .padding(.bottom, GL.s4)
        .sensoryFeedback(.success, trigger: saving) { _, new in new }
    }

    // MARK: Header row

    private var headerRow: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: GL.s4))
            : AnyLayout(HStackLayout(spacing: GL.s8))
        return layout {
            Text("LOG LAPS")
                .font(.glCaption)
                .tracking(1.4)
                .foregroundStyle(Color.glTextSecondary)
                .accessibilityHidden(true)
            if !typeSize.isAccessibilitySize { Spacer(minLength: GL.s8) }
            eventMenu
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var eventMenu: some View {
        Menu {
            Picker("Event", selection: Binding(get: { event }, set: { eventChoice = $0 })) {
                ForEach(eventOptions, id: \.self) { Text($0).tag($0) }
            }
        } label: {
            HStack(spacing: 6) {
                Text(event)
                    .font(.glLinkLabel())
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Color.glLink)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("Event")
        .accessibilityValue(event)
    }

    // MARK: Log

    private func logRun() {
        guard !saving, let set = store.activeSet else { return }
        store.logRun(eventName: event, driver: store.profile.firstName, setID: set.id, laps: laps)
        savedLaps = laps
        saving = true
        GLAccessibility.announce(SaveCelebration.message(laps: laps))
        guard !isDemo else { return }
        let hold = reduceMotion ? 1.2 : 1.5   // covers the 0.5 s fill + ~1.0 s hold
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(hold))
            if store.shouldShowNotificationPrimer { router.sheet = .notificationPrimer }
            withAnimation(.easeInOut(duration: reduceMotion ? 0.2 : 0.3)) { saving = false }
        }
    }
}

/// Liquid Glass rounded rect, or solid white with a hairline when Reduce Transparency is on.
private struct DockBackground: ViewModifier {
    let reduceTransparency: Bool
    let radius: CGFloat
    @ViewBuilder func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if reduceTransparency {
            content
                .background(Color.white, in: shape)
                .overlay(shape.strokeBorder(Color.glBorderStrong, lineWidth: 1))
        } else {
            content.glassEffect(.regular, in: .rect(cornerRadius: radius))
        }
    }
}

// MARK: - Laps counter

/// "−", the lap number and "+" with no container. Hold a button to auto-repeat (first repeat after 0.42 s, then
/// 0.26 s accelerating ×0.8 down to 0.06 s). At 1 / 99 the number shakes.
struct LapsCounter: View {
    @Binding var laps: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 44
    @State private var shake = 0
    @State private var holdTask: Task<Void, Never>?

    private static let range = 1...99

    var body: some View {
        HStack(spacing: GL.s8) {
            stepButton(symbol: "minus", fill: .glTile, glyph: .glAccentIcon, delta: -1)
            number
            stepButton(symbol: "plus", fill: .glButtonFill, glyph: .glTextOnAccent, delta: 1)
        }
        .sensoryFeedback(trigger: laps) { old, new in new > old ? .increase : .decrease }
        .sensoryFeedback(.warning, trigger: shake)
        .onDisappear { holdTask?.cancel() }
        .accessibilityRepresentation {
            Stepper("Laps", value: $laps, in: 1...99)
        }
    }

    private var number: some View {
        Text("\(laps)")
            .font(.system(size: typeSize.isAccessibilitySize ? min(numberSize, 40) : numberSize,
                          weight: .bold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(Color.glTextPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .contentTransition(reduceMotion ? .opacity : .numericText(value: Double(laps)))
            .frame(maxWidth: .infinity)
            .keyframeAnimator(initialValue: 0.0, trigger: shake) { content, x in
                content.offset(x: x)
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(reduceMotion ? 0 : -6, duration: 0.1)
                    LinearKeyframe(reduceMotion ? 0 : 4, duration: 0.1)
                    LinearKeyframe(0, duration: 0.1)
                }
            }
    }

    private func stepButton(symbol: String, fill: Color, glyph: Color, delta: Int) -> some View {
        let atBound = !Self.range.contains(laps + delta)
        return Button {} label: {
            Image(systemName: symbol)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(glyph)
        }
        .buttonStyle(LapStepButtonStyle(size: typeSize.isAccessibilitySize ? 48 : 56, fill: fill, atBound: atBound,
                                        reduceMotion: reduceMotion) { pressed in
            if pressed { beginHold(delta) } else { endHold() }
        })
        .accessibilityHidden(true)
    }

    @discardableResult
    private func step(_ delta: Int) -> Bool {
        let next = laps + delta
        guard Self.range.contains(next) else {
            shake += 1
            return false
        }
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.32, bounce: 0.15)) {
            laps = next
        }
        return true
    }

    private func beginHold(_ delta: Int) {
        holdTask?.cancel()
        guard step(delta) else { return }
        holdTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(420))
            var interval = 0.26
            while !Task.isCancelled {
                guard step(delta) else { return }
                try? await Task.sleep(for: .seconds(interval))
                interval = max(0.06, interval * 0.8)
            }
        }
    }

    private func endHold() {
        holdTask?.cancel()
        holdTask = nil
    }
}

/// Round step button: press scales to 0.88, release springs back with a bounce. Reports press changes.
private struct LapStepButtonStyle: ButtonStyle {
    let size: CGFloat
    let fill: Color
    let atBound: Bool
    let reduceMotion: Bool
    let onPressChange: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: size, height: size)
            .background(fill, in: Circle())
            .contentShape(Circle())
            .opacity(atBound ? 0.35 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.88 : 1)
            .animation(
                reduceMotion ? nil
                    : (configuration.isPressed ? .snappy(duration: 0.12) : .bouncy(duration: 0.4, extraBounce: 0.25)),
                value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in onPressChange(pressed) }
    }
}

// MARK: - Save celebration

/// Orange fill growing from the Log run button until it covers its container, then a drawn check badge and
/// "N laps saved". The host clips it to its own shape. Reduce Motion: the orange fades in and the check is fully drawn.
struct SaveCelebration: View {
    let laps: Int
    /// Centre of the Log run button in this view's own coordinate space.
    let origin: CGPoint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var covered = false
    @State private var badgeIn = false
    @State private var textIn = false
    @State private var checkProgress: CGFloat = 0

    static func message(laps: Int) -> String { laps == 1 ? "1 lap saved" : "\(laps) laps saved" }

    var body: some View {
        GeometryReader { geo in
            let radius = [CGPoint(x: 0, y: 0), CGPoint(x: geo.size.width, y: 0),
                          CGPoint(x: 0, y: geo.size.height), CGPoint(x: geo.size.width, y: geo.size.height)]
                .map { hypot($0.x - origin.x, $0.y - origin.y) }.max() ?? 0
            ZStack {
                Circle()
                    .fill(Color.glButtonFill)
                    .frame(width: radius * 2, height: radius * 2)
                    .scaleEffect(reduceMotion || covered ? 1 : 0.001)
                    .opacity(reduceMotion && !covered ? 0 : 1)
                    .position(origin)
                    .accessibilityHidden(true)

                VStack(spacing: GL.s8) {
                    ZStack {
                        Circle().fill(Color.glTextOnAccent.opacity(0.10))
                        CheckmarkShape()
                            .trim(from: 0, to: checkProgress)
                            .stroke(Color.glTextOnAccent, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                            .frame(width: 22, height: 22)
                    }
                    .frame(width: 44, height: 44)
                    .scaleEffect(reduceMotion || badgeIn ? 1 : 0.6)
                    .opacity(badgeIn ? 1 : 0)

                    Text(Self.message(laps: laps))
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.glTextOnAccent)
                        .opacity(textIn ? 1 : 0)
                        .offset(y: reduceMotion || textIn ? 0 : 6)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(Self.message(laps: laps))
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .task { await play() }
    }

    private func play() async {
        if reduceMotion {
            checkProgress = 1
            withAnimation(.easeOut(duration: 0.2)) { covered = true; badgeIn = true; textIn = true }
            return
        }
        withAnimation(.easeInOut(duration: 0.5)) { covered = true }
        try? await Task.sleep(for: .milliseconds(350))
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { badgeIn = true }
        withAnimation(.easeOut(duration: 0.35)) { checkProgress = 1 }
        try? await Task.sleep(for: .milliseconds(150))
        withAnimation(.easeOut(duration: 0.3)) { textIn = true }
    }
}

// MARK: - Previews

#Preview("LapDock") {
    ZStack(alignment: .bottom) {
        Color.glBGGrouped.ignoresSafeArea()
        LapDock()
    }
    .environment(AppStore.makePreview())
    .environment(Router())
}

#Preview("LapDock celebrating") {
    ZStack(alignment: .bottom) {
        Color.glBGGrouped.ignoresSafeArea()
        LapDock(celebrating: true)
    }
    .environment(AppStore.makePreview())
    .environment(Router())
}

#Preview("LapDock AX3") {
    ZStack(alignment: .bottom) {
        Color.glBGGrouped.ignoresSafeArea()
        LapDock()
    }
    .environment(AppStore.makePreview())
    .environment(Router())
    .dynamicTypeSize(.accessibility3)
}
