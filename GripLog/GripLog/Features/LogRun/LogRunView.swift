import SwiftUI

/// Log a run sheet. Rotations on: Event / Driver / Set, Laps stepper, note. Rotations off: Race/Practice pills,
/// the same rows, "Tires used" chips and a note.
struct LogRunView: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss

    @State private var eventChoice: String?
    @State private var driverChoice: String?
    @State private var setChoice: UUID?
    @State private var laps = 1
    @State private var kind: RunKind = .race
    @State private var tiresUsed: Set<TirePosition> = Set(TirePosition.allCases)
    @State private var note = ""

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

    private var canSave: Bool { tracksRotations || !tiresUsed.isEmpty }

    var body: some View {
        GLScreen(
            title: "Log a run", subtitle: subtitle,
            leading: { GLCloseButton() },
            bottomBar: { PrimaryButton("Save run", action: save).disabled(!canSave) }
        ) {
            VStack(spacing: GL.s16) {
                if !tracksRotations {
                    SegmentedPills(selection: $kind, options: RunKind.allCases) { $0.title }
                }
                GroupedCard {
                    pickerRow("Event", value: event, selection: Binding(get: { event }, set: { eventChoice = $0 }),
                              options: eventOptions.map { ($0, $0) })
                    pickerRow("Driver", value: driver, selection: Binding(get: { driver }, set: { driverChoice = $0 }),
                              options: driverOptions.map { ($0, $0) })
                    setRow
                }
                if tracksRotations {
                    lapsRow
                } else {
                    tiresCard
                }
                noteField
            }
        }
        .animation(.smooth, value: tracksRotations)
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
        HStack(spacing: GL.s8) {
            Text(label).font(.glRow).foregroundStyle(Color.glTextPrimary)
            Spacer(minLength: GL.s8)
            Text(value).font(.glValue).foregroundStyle(Color.glTextSecondary).lineLimit(1)
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.glTextSecondary.opacity(0.6))
        }
        .padding(.horizontal, GL.s12)
        .padding(.vertical, GL.s8)
        .frame(minHeight: GL.rowMinHeight)
        .contentShape(Rectangle())
    }

    private var lapsRow: some View {
        HStack(spacing: GL.s12) {
            Text("Laps").font(.glRow).foregroundStyle(Color.glTextPrimary)
            Spacer(minLength: 0)
            Text("\(laps)").font(.glRowStrong).foregroundStyle(Color.glTextPrimary)
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(laps)))
            HStack(spacing: 0) {
                stepButton("minus", label: "Fewer laps", enabled: laps > 1) { laps = max(1, laps - 1) }
                Rectangle().fill(Color.glDivider).frame(width: 1, height: 18)
                stepButton("plus", label: "More laps", enabled: laps < 99) { laps = min(99, laps + 1) }
            }
            .background(Color(hex: 0x767680, opacity: 0.12), in: Capsule())
        }
        .padding(.horizontal, GL.s12)
        .frame(minHeight: GL.rowMinHeight)
        .animation(.snappy, value: laps)
        .accessibilityElement(children: .contain)
    }

    private func stepButton(_ symbol: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button {
            action()
            GLHaptics.tap()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.glTextPrimary.opacity(enabled ? 1 : 0.3))
                .frame(width: 46, height: 34)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    private var tiresCard: some View {
        VStack(alignment: .leading, spacing: GL.s12) {
            Text("Tires used").font(.glRow).foregroundStyle(Color.glTextPrimary)
            HStack(spacing: 8) {
                ForEach(TirePosition.allCases) { p in
                    TireChip(position: p, isOn: tiresUsed.contains(p)) {
                        if tiresUsed.contains(p) { tiresUsed.remove(p) } else { tiresUsed.insert(p) }
                        GLHaptics.tap()
                    }
                }
            }
        }
        .padding(GL.s12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glCardBackground()
    }

    private var noteField: some View {
        TextField("Add a note (optional)", text: $note, axis: .vertical)
            .font(.glRow)
            .lineLimit(1...4)
            .padding(.horizontal, GL.s16)
            .padding(.vertical, 14)
            .glCardBackground(radius: 16)
    }

    // MARK: Save

    private func save() {
        store.logRun(eventName: event, driver: driver, setID: selectedSet?.id, laps: laps,
                     kind: tracksRotations ? .race : kind,
                     tiresUsed: tracksRotations ? Set(TirePosition.allCases) : tiresUsed,
                     note: note.trimmingCharacters(in: .whitespacesAndNewlines))
        GLHaptics.success()
        if store.shouldShowNotificationPrimer {
            router.sheet = .notificationPrimer
        } else {
            dismiss()
        }
    }
}

private struct TireChip: View {
    let position: TirePosition
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Capsule().fill(Color.glInk).frame(width: 6, height: 14)
                Text(position.short).font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.glAccent)
            }
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(isOn ? Color.glAccentSoft : Color.clear,
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(isOn ? Color.glAccent : Color.glDivider, lineWidth: isOn ? 1.5 : 1))
            .opacity(isOn ? 1 : 0.7)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(position.name)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

#Preview("Rotations on") {
    let store = AppStore.preview
    store.tracksRotations = true
    return NavigationStack { LogRunView() }
        .environment(store)
        .environment(Router())
}

#Preview("Rotations off") {
    let store = AppStore.preview
    store.tracksRotations = false
    return NavigationStack { LogRunView() }
        .environment(store)
        .environment(Router())
}
