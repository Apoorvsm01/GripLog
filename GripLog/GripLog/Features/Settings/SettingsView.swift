import SwiftUI

struct SettingsView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var showCalendarAlert = false
    @State private var confirmSignOut = false
    @State private var showOnboardingReplay = false
    @State private var tipsReset = false

    private var version: String {
        let info = Bundle.main.infoDictionary
        let v = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = info?["CFBundleVersion"] as? String ?? "1"
        return "GripLog \(v) (\(b))"
    }

    var body: some View {
        @Bindable var store = store
        GLScreen(title: "Settings", leading: { GLCloseButton() }) {
            VStack(alignment: .leading, spacing: GL.s12) {
                NavigationLink {
                    CarProfileView(isEditing: true)
                } label: {
                    HStack(spacing: GL.s12) {
                        Text(store.profile.initial)
                            .font(.glRowStrong)
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Color.glAccentStrong, in: Circle())
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.profile.firstName).font(.glRowStrong).foregroundStyle(Color.glTextPrimary)
                            Text(store.profile.carSummary).font(.glRowSub).foregroundStyle(Color.glTextSecondary)
                        }
                        Spacer()
                        chevron
                    }
                    .padding(GL.s12)
                    .glCardBackground()
                }
                .buttonStyle(.plain)

                SectionCaption("Appearance")
                    .padding(.top, GL.s4)
                GroupedCard(dividerInset: 52) {
                    FormRowToggle(icon: "car.side", label: "Show 3D car on Home", isOn: $store.showCarOnHome)
                }

                SectionCaption("Notifications")
                    .padding(.top, GL.s4)
                GroupedCard(dividerInset: 52) {
                    FormRowToggle(icon: "arrow.triangle.2.circlepath", label: "Track rotations",
                                  isOn: Binding(get: { store.tracksRotations ?? false },
                                                set: { store.setTracksRotations($0) }))
                    FormRowToggle(icon: "bell", label: "Rotation reminders", isOn: $store.rotationReminders)
                    FormRowToggle(icon: "person.2", label: "Teammate logs", isOn: $store.teammateLogs)
                    FormRow(icon: "repeat", label: "Rotate every") {
                        Menu {
                            Picker("Rotate every", selection: $store.rotateEvery) {
                                ForEach(3...15, id: \.self) { n in Text("\(n) runs").tag(n) }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text("\(store.rotateEvery) runs").font(.glValue)
                                Image(systemName: "chevron.up.chevron.down").font(.system(size: 12, weight: .semibold))
                                    .accessibilityHidden(true)
                            }
                            .foregroundStyle(Color.glTextSecondary)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Rotate every")
                        .accessibilityValue("\(store.rotateEvery) runs")
                    }
                }

                GroupedCard(dividerInset: 52) {
                    FormRow(icon: "calendar", label: "Calendar",
                            value: store.calendarConnected ? "Connected" : "Not connected",
                            showsChevron: true) {
                        showCalendarAlert = true
                    }
                    exportRow
                    NavigationLink { PrivacyView() } label: {
                        FormRow(icon: "shield", label: "Privacy", showsChevron: true)
                    }
                    .buttonStyle(RowPressStyle())
                    NavigationLink { CreateAccountView() } label: {
                        FormRow(icon: "person.badge.plus", label: "Create account", showsChevron: true)
                    }
                    .buttonStyle(RowPressStyle())
                    FormRow(icon: "rectangle.portrait.and.arrow.right", label: "Sign out", labelColor: .glLink) {
                        confirmSignOut = true
                    }
                }

                SectionCaption("Help")
                    .padding(.top, GL.s4)
                GroupedCard(dividerInset: 52) {
                    FormRow(icon: "play.rectangle", label: "Replay onboarding",
                            sublabel: "Walk through the intro again", showsChevron: true) {
                        showOnboardingReplay = true
                    }
                    FormRow(icon: "lightbulb", label: "Show tips again",
                            sublabel: "Bring back the coach marks",
                            value: tipsReset ? "Reset" : "") {
                        store.resetTips()
                        tipsReset = true
                        GLHaptics.success()
                        GLAccessibility.announce("Tips reset. They will show again.")
                    }
                }

                Text(version)
                    .font(.glFootnote)
                    .foregroundStyle(Color.glTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, GL.s8)
            }
        }
        .fullScreenCover(isPresented: $showOnboardingReplay) {
            // Finishing (Get Started or Skip) only dismisses: no sign-out, no data change.
            OnboardingView(onFinish: { showOnboardingReplay = false })
        }
        .alert(store.calendarConnected ? "Disconnect Calendar?" : "Connect Calendar?", isPresented: $showCalendarAlert) {
            Button("Cancel", role: .cancel) {}
            Button(store.calendarConnected ? "Disconnect" : "Connect") {
                store.calendarConnected.toggle()
            }
        } message: {
            Text(store.calendarConnected
                 ? "GripLog will stop reading events from your calendar."
                 : "GripLog can import your race days from your calendar.")
        }
        .confirmationDialog("Sign out of GripLog?", isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("Sign out", role: .destructive) {
                dismiss()
                store.signOut()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    @ViewBuilder
    private var exportRow: some View {
        if let url = store.csvExportFileURL() {
            ShareLink(item: url) {
                FormRow(icon: "square.and.arrow.down", label: "Export tire data", showsChevron: true)
            }
            .buttonStyle(RowPressStyle())
        } else {
            FormRow(icon: "square.and.arrow.down", label: "Export tire data", value: "Unavailable")
        }
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Color.glTextSecondary.opacity(0.75))
            .accessibilityHidden(true)
    }
}

private struct PrivacyView: View {
    var body: some View {
        GLScreen(title: "Privacy", leading: { GLBackButton() }) {
            VStack(alignment: .leading, spacing: GL.s12) {
                Text("Your data stays yours")
                    .font(.glRowStrong)
                Text("GripLog stores your tire sets, runs and events on this device. Teammates only see the runs and tire sets you log to a shared team.")
                Text("We don't sell your data or share it with advertisers. You can export everything as a CSV from Settings at any time, and signing out never deletes your logs.")
            }
            .font(.glRow)
            .foregroundStyle(Color.glTextPrimary)
            .padding(GL.s16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glCardBackground()
        }
    }
}

#Preview {
    NavigationStack { SettingsView() }
        .environment(AppStore.preview)
        .environment(Router())
}

#Preview("Settings, car toggle on") {
    let store = AppStore.makePreview()
    store.showCarOnHome = true
    return NavigationStack { SettingsView() }
        .environment(store)
        .environment(Router())
}

#Preview("Settings AX3") {
    NavigationStack { SettingsView() }
        .environment(AppStore.preview)
        .environment(Router())
        .dynamicTypeSize(.accessibility3)
}
