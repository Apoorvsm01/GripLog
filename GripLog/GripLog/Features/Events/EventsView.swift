import SwiftUI

struct EventsView: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router
    @State private var showImport = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GLScreen(
            title: "Events",
            subtitle: store.teamName,
            scrolls: !store.events.isEmpty,
            trailing: { TabHeaderButtons() },
            bottomBar: { addButton }
        ) {
            if store.events.isEmpty {
                emptyContent
            } else {
                list
            }
        }
        .sheet(isPresented: $showImport) {
            NavigationStack { ImportCalendarSheet() }
        }
        .glEntranceCompletes("events")
    }

    private var addButton: some View {
        PrimaryButton("Add event") { router.sheet = .addEvent }
            .coachTip(id: TipID.eventsAdd, title: "Add an event",
                      message: "Import from your calendar or add one by hand.",
                      arrowEdge: .bottom)
            .zIndex(1)
    }

    private var emptyContent: some View {
        VStack(spacing: GL.s24) {
            EmptyState(symbol: "calendar", title: "No events yet",
                       message: "Add race days to group your runs and compare conditions.")
            TextLinkButton("Import from Calendar") { showImport = true }
        }
        .padding(.top, GL.s24)
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: GL.s12) {
            if !store.upcomingEvents.isEmpty {
                SectionCaption("Upcoming")
                eventList(store.upcomingEvents, startIndex: 0)
            }
            if !store.pastEvents.isEmpty {
                SectionCaption("Past").padding(.top, GL.s8)
                eventList(store.pastEvents, startIndex: store.upcomingEvents.count)
            }
            TextLinkButton("Import from Calendar") { showImport = true }
        }
    }

    private func eventList(_ events: [RaceEvent], startIndex: Int) -> some View {
        VStack(spacing: GL.s8) {
            ForEach(Array(events.enumerated()), id: \.element.id) { index, event in
                EventCard(event: event) {
                    withAnimation(reduceMotion ? nil : .default) { store.deleteEvent(id: event.id) }
                }
                .glStaggeredEntrance(index: startIndex + index, isActive: GLEntranceSession.shouldPlay("events"))
                .transition(.glRowInsertion)
            }
        }
    }
}

private struct EventCard: View {
    @Environment(AppStore.self) private var store
    let event: RaceEvent
    let onDelete: () -> Void
    @State private var offset: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let revealWidth: CGFloat = 88

    private var runsThatDay: Int {
        store.runs.filter { Calendar.current.isDate($0.date, inSameDayAs: event.date) }.count
    }

    private var tireSetName: String? { store.tireSet(id: event.setID)?.name }

    var body: some View {
        ZStack(alignment: .trailing) {
            Button(role: .destructive, action: onDelete) {
                Image(systemName: "trash")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: revealWidth)
                    .frame(maxHeight: .infinity)
                    .background(Color.glDanger, in: RoundedRectangle(cornerRadius: GL.cardRadius, style: .continuous))
            }
            .accessibilityHidden(true) // VoiceOver uses the "Delete" custom action on the card instead
            .opacity(offset < 0 ? 1 : 0)

            card
                .offset(x: offset)
                .gesture(
                    DragGesture(minimumDistance: 20)
                        .onChanged { v in
                            guard abs(v.translation.width) > abs(v.translation.height) else { return }
                            offset = max(-revealWidth - 12, min(0, v.translation.width))
                        }
                        .onEnded { v in
                            withAnimation(reduceMotion ? nil : .snappy) {
                                offset = v.translation.width < -revealWidth / 2 ? -revealWidth - 8 : 0
                            }
                        }
                )
        }
        .accessibilityAction(named: "Delete", onDelete)
    }

    private var card: some View {
        HStack(spacing: GL.s12) {
            IconTile("calendar", size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(event.name).font(.glRowStrong).foregroundStyle(Color.glTextPrimary)
                Text(event.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute()))
                    .font(.glRowSub).foregroundStyle(Color.glTextSecondary)
                if !event.location.isEmpty {
                    Label(event.location, systemImage: "mappin.and.ellipse")
                        .font(.glRowSub).foregroundStyle(Color.glTextSecondary)
                }
                HStack(spacing: GL.s8) {
                    if let tireSetName { Text(tireSetName) }
                    if tireSetName != nil { Text("·") }
                    Text(runsThatDay == 1 ? "1 run logged" : "\(runsThatDay) runs logged")
                }
                .font(.glRowSub).foregroundStyle(Color.glTextSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(GL.s12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glCardBackground()
        .accessibilityElement(children: .combine)
    }
}

private struct ImportCalendarSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private struct Sample: Identifiable {
        let id = UUID()
        let name: String
        let detail: String
    }

    private var samples: [Sample] {
        let cal = Calendar.current
        func d(_ offset: Int) -> String {
            let date = cal.date(byAdding: .day, value: offset, to: .now) ?? .now
            return date.formatted(.dateTime.month(.abbreviated).day()) + " · 8:00 AM"
        }
        return [
            Sample(name: "Detroit Autocross", detail: d(1)),
            Sample(name: "Summit Point Track Day", detail: d(14)),
            Sample(name: "Lime Rock Open House", detail: d(-9))
        ]
    }

    var body: some View {
        GLScreen(
            title: "Import events",
            subtitle: "From your Calendar",
            leading: { GLCloseButton() },
            bottomBar: {
                PrimaryButton("Import \(samples.count) events") {
                    store.importSampleEvents()
                    GLHaptics.success()
                    dismiss()
                }
            }
        ) {
            GroupedCard(dividerInset: 52) {
                ForEach(samples) { s in
                    FormRow(icon: "calendar", label: s.name, sublabel: s.detail) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(Color.glAccentIcon)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
    }
}

#Preview("Empty") {
    NavigationStack { EventsView() }
        .environment(AppStore.previewEmpty)
        .environment(Router())
}

#Preview("Events") {
    NavigationStack { EventsView() }
        .environment(AppStore.preview)
        .environment(Router())
}
