import SwiftUI

/// Log a run sheet (half-height by default). Event row (+ Driver when there is more than one), the laps counter and a
/// pinned "Save run" button fit the medium detent; Set, Race/Practice and the note live below, reachable at the large detent.
/// A logged run always applies to all four tires.
struct LogRunView: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var eventChoice: String?
    @State private var driverChoice: String?
    @State private var setChoice: UUID?
    @State private var laps = 1
    @State private var kind: RunKind = .race
    @State private var note = ""

    // Save animation
    @State private var saving = false
    @State private var savedLaps = 1
    @State private var saveOrigin: CGPoint = .zero

    private var tracksRotations: Bool { store.tracksRotations == true }

    // MARK: Effective selections (defaults until the user picks something)

    private var eventOptions: [String] {
        var names: [String] = []
        for e in store.upcomingEvents + store.pastEvents where !names.contains(e.name) { names.append(e.name) }
        return names.isEmpty ? ["No event"] : names
    }
    private var driverOptions: [String] {
        var names = [store.profile.firstName]
        for t in store.teammates where t.status == .joined && !names.contains(t.name) { names.append(t.name) }
        return names
    }
    private var event: String { eventChoice ?? store.currentEvent?.name ?? "No event" }
    private var driver: String { driverChoice ?? store.profile.firstName }
    private var selectedSet: TireSet? { store.tireSet(id: setChoice) ?? store.activeSet }

    private var subtitle: String {
        let setName = selectedSet?.name ?? "no set"
        let hasEvent = eventChoice != nil || store.currentEvent != nil
        return hasEvent ? "Saved to \(setName) · \(event)" : "Saved to \(setName)"
    }

    var body: some View {
        GLScreen(
            title: "Log a run", subtitle: subtitle,
            leading: { GLCloseButton() },
            bottomBar: {
                PrimaryButton("Save run", action: save)
                    .onGeometryChange(for: CGPoint.self) { proxy in
                        let frame = proxy.frame(in: .global)
                        return CGPoint(x: frame.midX, y: frame.midY)
                    } action: { saveOrigin = $0 }
            }
        ) {
            VStack(spacing: GL.s16) {
                GroupedCard {
                    pickerRow("Event", value: event, selection: Binding(get: { event }, set: { eventChoice = $0 }),
                              options: eventOptions.map { ($0, $0) })
                    if driverOptions.count > 1 {
                        pickerRow("Driver", value: driver, selection: Binding(get: { driver }, set: { driverChoice = $0 }),
                                  options: driverOptions.map { ($0, $0) })
                    }
                }
                LapsCounter(laps: $laps)

                // Below the medium detent.
                if !tracksRotations {
                    SegmentedPills(selection: $kind, options: RunKind.allCases) { $0.title }
                }
                GroupedCard { setRow }
                noteField
            }
        }
        .glAnimation(.smooth, value: tracksRotations)
        .interactiveDismissDisabled(saving)
        .sensoryFeedback(.success, trigger: saving) { _, new in new }
        .overlay {
            if saving {
                SaveCelebration(laps: savedLaps, origin: saveOrigin)
                    .ignoresSafeArea()
            }
        }
    }

    // MARK: Rows

    private func pickerRow(_ label: String, value: String, selection: Binding<String>,
                           options: [(id: String, title: String)]) -> some View {
        Menu {
            Picker(label, selection: selection) {
                ForEach(options, id: \.id) { Text($0.title).tag($0.id) }
            }
        } label: {
            menuLabel(label, value: value)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityValue(value)
    }

    private var setRow: some View {
        Menu {
            Picker("Set", selection: Binding(get: { selectedSet?.id }, set: { setChoice = $0 })) {
                ForEach(store.tireSets) { Text($0.name).tag(Optional($0.id)) }
            }
        } label: {
            menuLabel("Set", value: selectedSet?.name ?? "None")
        }
        .buttonStyle(.plain)
        .disabled(store.tireSets.isEmpty)
        .accessibilityLabel("Set")
        .accessibilityValue(selectedSet?.name ?? "None")
    }

    private func menuLabel(_ label: String, value: String) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: GL.s4))
            : AnyLayout(HStackLayout(spacing: GL.s8))
        return layout {
            Text(label).font(.glRow).foregroundStyle(Color.glTextPrimary)
            if !typeSize.isAccessibilitySize { Spacer(minLength: GL.s8) }
            HStack(spacing: GL.s8) {
                Text(value).font(.glValue).foregroundStyle(Color.glTextSecondary)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.glTextSecondary.opacity(0.75))
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, GL.s12)
        .padding(.vertical, GL.s8)
        .frame(minHeight: GL.rowMinHeight)
        .contentShape(Rectangle())
    }

    private var noteField: some View {
        TextField("Note", text: $note,
                  prompt: Text("Add a note (optional)").foregroundStyle(Color.glPlaceholder),
                  axis: .vertical)
            .font(.glRow)
            .foregroundStyle(Color.glTextPrimary)
            .lineLimit(1...4)
            .padding(.horizontal, GL.s16)
            .padding(.vertical, 14)
            .glCardBackground(radius: 16)
    }

    // MARK: Save

    private func save() {
        guard !saving else { return }
        // The store write happens immediately so Undo (Home toast) works as soon as the sheet is gone.
        store.logRun(eventName: event, driver: driver, setID: selectedSet?.id, laps: laps,
                     kind: tracksRotations ? .race : kind,
                     note: note.trimmingCharacters(in: .whitespacesAndNewlines))
        savedLaps = laps
        saving = true
        GLAccessibility.announce(SaveCelebration.message(laps: laps))
        let hold = reduceMotion ? 1.0 : 1.25
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(hold))
            if store.shouldShowNotificationPrimer {
                router.sheet = .notificationPrimer
            } else {
                dismiss()
            }
        }
    }
}

// MARK: - Laps counter ("balanced pair")

/// White capsule with a round "−" tile, the lap number and a round "+" button. Hold a button to auto-repeat
/// (first repeat after 0.42 s, then 0.26 s accelerating ×0.8 down to 0.06 s). At 1 / 99 the number shakes.
private struct LapsCounter: View {
    @Binding var laps: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 56
    @State private var shake = 0
    @State private var holdTask: Task<Void, Never>?

    private static let range = 1...99

    var body: some View {
        VStack(spacing: GL.s8) {
            HStack(spacing: 0) {
                stepButton(symbol: "minus", fill: .glTile, glyph: .glAccentIcon, delta: -1)
                number
                stepButton(symbol: "plus", fill: .glButtonFill, glyph: .glTextOnAccent, delta: 1)
            }
            .padding(8)
            .frame(maxWidth: .infinity, minHeight: 76)
            .background(Color.glSurface, in: Capsule())

            Text("LAPS")
                .font(.glCaption)
                .tracking(1.4)
                .foregroundStyle(Color.glTextSecondary)
        }
        .sensoryFeedback(trigger: laps) { old, new in new > old ? .increase : .decrease }
        .sensoryFeedback(.warning, trigger: shake)
        .onDisappear { holdTask?.cancel() }
        // Exposed as one adjustable element ("Laps, 3") with increment / decrement.
        .accessibilityRepresentation {
            Stepper("Laps", value: $laps, in: 1...99)
        }
    }

    private var number: some View {
        Text("\(laps)")
            .font(.system(size: numberSize, weight: .bold, design: .rounded))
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
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(glyph)
        }
        .buttonStyle(LapStepButtonStyle(fill: fill, atBound: atBound, reduceMotion: reduceMotion) { pressed in
            if pressed { beginHold(delta) } else { endHold() }
        })
        .accessibilityHidden(true)
    }

    // MARK: Stepping

    /// Steps once; at a bound it shakes the number instead (and reports `false`).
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

/// 60 pt circle button: press scales to 0.88, release springs back with a bounce. Reports press changes.
private struct LapStepButtonStyle: ButtonStyle {
    let fill: Color
    let atBound: Bool
    let reduceMotion: Bool
    let onPressChange: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: 60, height: 60)
            .background(fill, in: Circle())
            .contentShape(Circle())
            .opacity(atBound ? 0.35 : 1)   // non-text graphic: exempt from the 4.5:1 text rule
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.88 : 1)
            .animation(
                reduceMotion ? nil
                    : (configuration.isPressed ? .snappy(duration: 0.12) : .bouncy(duration: 0.4, extraBounce: 0.25)),
                value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in onPressChange(pressed) }
    }
}

// MARK: - Save celebration

/// Orange fill that grows from the Save button until it covers the sheet, then a drawn check mark and "N laps saved".
/// Reduce Motion: the orange fades in over 0.2 s and the check mark is fully drawn.
struct SaveCelebration: View {
    let laps: Int
    /// Centre of the Save button in global coordinates.
    let origin: CGPoint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var covered = false
    @State private var badgeIn = false
    @State private var textIn = false
    @State private var checkProgress: CGFloat = 0

    static func message(laps: Int) -> String { laps == 1 ? "1 lap saved" : "\(laps) laps saved" }

    var body: some View {
        GeometryReader { geo in
            let frame = geo.frame(in: .global)
            let centre = CGPoint(x: origin.x - frame.minX, y: origin.y - frame.minY)
            let radius = [CGPoint(x: 0, y: 0), CGPoint(x: geo.size.width, y: 0),
                          CGPoint(x: 0, y: geo.size.height), CGPoint(x: geo.size.width, y: geo.size.height)]
                .map { hypot($0.x - centre.x, $0.y - centre.y) }.max() ?? 0
            ZStack {
                Circle()
                    .fill(Color.glButtonFill)
                    .frame(width: radius * 2, height: radius * 2)
                    .scaleEffect(reduceMotion || covered ? 1 : 0.001)
                    .opacity(reduceMotion && !covered ? 0 : 1)
                    .position(centre)
                    .accessibilityHidden(true)

                VStack(spacing: GL.s16) {
                    ZStack {
                        Circle().fill(Color.glTextOnAccent.opacity(0.10))
                        CheckmarkShape()
                            .trim(from: 0, to: checkProgress)
                            .stroke(Color.glTextOnAccent, style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
                            .frame(width: 40, height: 40)
                    }
                    .frame(width: 84, height: 84)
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
        .ignoresSafeArea()
        // No .clipped(): the sheet already clips, and clipping here cut the fill off above the home indicator.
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

#Preview("Log a run (medium)") {
    Color.glBGGrouped.ignoresSafeArea()
        .sheet(isPresented: .constant(true)) {
            NavigationStack { LogRunView() }
                .environment(AppStore.preview)
                .environment(Router())
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
}

#Preview("Rotations off (large)") {
    let store = AppStore.preview
    store.tracksRotations = false
    return NavigationStack { LogRunView() }
        .environment(store)
        .environment(Router())
}

#Preview("Save celebration") {
    SaveCelebration(laps: 12, origin: CGPoint(x: 201, y: 800))
}
