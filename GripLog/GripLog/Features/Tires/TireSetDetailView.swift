import SwiftUI

struct TireSetDetailView: View {
    let setID: UUID
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false

    var body: some View {
        if let set = store.tireSet(id: setID) {
            content(set)
        } else {
            GLScreen(title: "Tire set", leading: { GLBackButton() }) {
                EmptyState(symbol: "scope", title: "Set not found", message: "This tire set no longer exists.")
                    .padding(.top, 60)
            }
        }
    }

    private func status(_ set: TireSet) -> String {
        let runs = "\(set.runCount) \(set.runCount == 1 ? "run" : "runs")"
        if store.tracksRotations == true {
            if store.isRotationDue(for: set) { return "Rotation due for \(set.name) · \(runs)" }
            return "\(set.name) · \(runs) · rotate every \(store.rotateEvery) runs"
        }
        return "\(set.name) · \(runs)"
    }

    private func content(_ set: TireSet) -> some View {
        let setRuns = store.runs(for: set).sorted { $0.date > $1.date }
        let due = store.isRotationDue(for: set)
        return GLScreen(
            title: set.name,
            subtitle: set.isInUse ? "In use · \(set.detailLine)" : set.detailLine,
            leading: { GLBackButton() }
        ) {
            VStack(alignment: .leading, spacing: GL.s16) {
                CarDiagramCard(status: status(set), highlighted: due ? Set(TirePosition.allCases) : [])

                HStack(spacing: 8) {
                    StatTile(icon: "flag", label: "Runs", value: "\(set.runCount)")
                    StatTile(icon: "stopwatch", label: "Laps", value: "\(setRuns.reduce(0) { $0 + $1.laps })")
                    if store.tracksRotations == true {
                        StatTile(icon: "arrow.triangle.2.circlepath", label: "Last rotated",
                                 value: set.lastRotated.map { $0.formatted(.dateTime.month(.abbreviated).day()) } ?? "Never")
                    }
                }

                SectionCaption("Tire details")
                GroupedCard(dividerInset: 52) {
                    FormRow(icon: "tag", label: "Brand", value: set.brand.isEmpty ? "—" : set.brand)
                    FormRow(icon: "car.side", label: "Model", value: set.model.isEmpty ? "—" : set.model)
                    FormRow(icon: "number", label: "Size", value: set.size.isEmpty ? "—" : set.size)
                    FormRow(icon: "calendar", label: "Year", value: String(set.year))
                }

                actions(set)

                if !setRuns.isEmpty {
                    SectionCaption("Recent runs")
                    GroupedCard(dividerInset: 0) {
                        ForEach(setRuns.prefix(5)) { run in
                            FormRow(label: run.eventName,
                                    sublabel: "\(run.driver) · \(run.date.formatted(.dateTime.month(.abbreviated).day()))",
                                    value: "\(run.laps) \(run.laps == 1 ? "lap" : "laps")")
                        }
                    }
                }

                GroupedCard {
                    FormRow(icon: "trash", label: "Delete set", labelColor: .red, action: { confirmDelete = true })
                }
            }
            .padding(.horizontal, GL.pad)
            .padding(.bottom, GL.s24)
        }
        .confirmationDialog("Delete \(set.name)?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete set", role: .destructive) {
                store.deleteTireSet(id: set.id)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This also deletes the runs logged on this set. This can't be undone.")
        }
    }

    @ViewBuilder
    private func actions(_ set: TireSet) -> some View {
        if !set.isInUse || store.tracksRotations == true {
            GroupedCard(dividerInset: 52) {
                if !set.isInUse {
                    FormRow(icon: "checkmark.circle", label: "Use this set", action: {
                        store.setInUse(id: set.id)
                        GLHaptics.success()
                    })
                }
                if store.tracksRotations == true {
                    NavigationLink {
                        RotateTiresView(setID: set.id)
                    } label: {
                        FormRow(icon: "arrow.triangle.2.circlepath", label: "Rotate tires", showsChevron: true)
                    }
                    .buttonStyle(RowPressStyle())
                }
            }
        }
    }
}

#Preview {
    let store = AppStore.preview
    return NavigationStack { TireSetDetailView(setID: store.activeSet?.id ?? UUID()) }
        .environment(store)
        .environment(Router())
}
