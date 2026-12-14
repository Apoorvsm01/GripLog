import SwiftUI

struct AddEventView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var date = Date.now
    @State private var location = ""
    @State private var setID: UUID?
    @State private var remind = true

    private var canSave: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        GLScreen(
            title: "New event",
            leading: { GLCloseButton() },
            trailing: { GLHeaderTextButton("Save", isEnabled: canSave) { save() } }
        ) {
            VStack(spacing: GL.s12) {
                GroupedCard {
                    FormRowTextField(icon: "person", label: "Name", text: $name, prompt: "Enter name")
                    FormRow(icon: "calendar", label: "Date") {
                        DatePicker("Date", selection: $date, displayedComponents: [.date, .hourAndMinute])
                            .labelsHidden()
                            .tint(.glAccent)
                    }
                    FormRowTextField(icon: "mappin.and.ellipse", label: "Location", text: $location, prompt: "Optional")
                }
                GroupedCard {
                    FormRow(icon: "scope", label: "Tire set") {
                        Menu {
                            Picker("Tire set", selection: $setID) {
                                Text("None").tag(UUID?.none)
                                ForEach(store.tireSets) { set in
                                    Text(set.name).tag(UUID?.some(set.id))
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text(store.tireSet(id: setID)?.name ?? "None").font(.glValue)
                                Image(systemName: "chevron.up.chevron.down").font(.system(size: 12, weight: .semibold))
                            }
                            .foregroundStyle(Color.glTextSecondary)
                        }
                    }
                    FormRowToggle(icon: "bell", label: "Remind me to log", isOn: $remind)
                }
            }
        }
        .onAppear { if setID == nil { setID = store.activeSet?.id } }
    }

    private func save() {
        guard canSave else { return }
        store.addEvent(RaceEvent(name: name.trimmingCharacters(in: .whitespaces), date: date,
                                 location: location.trimmingCharacters(in: .whitespaces),
                                 setID: setID, remind: remind))
        GLHaptics.success()
        dismiss()
    }
}

#Preview {
    NavigationStack { AddEventView() }
        .environment(AppStore.preview)
        .environment(Router())
}
