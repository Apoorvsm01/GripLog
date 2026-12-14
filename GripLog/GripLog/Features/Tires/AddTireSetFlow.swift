import SwiftUI

/// Add a tire set: name -> details (+ simulated sidewall scan) -> optional "track rotations?" choice.
struct AddTireSetFlow: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var brand = ""
    @State private var model = ""
    @State private var size = ""
    @State private var showDetails = false

    private var defaultName: String { "Set \(store.tireSets.count + 1)" }
    private var isFirst: Bool { store.tireSets.isEmpty }

    var body: some View {
        GLScreen(
            title: isFirst ? "Add your first set" : "Add a tire set",
            subtitle: "Name a set, then check each tire.",
            scrolls: false,
            leading: { GLCloseButton() },
            bottomBar: {
                PrimaryButton("Save set") { showDetails = true }
            }
        ) {
            VStack(alignment: .leading, spacing: GL.s12) {
                GroupedCard {
                    FormRowTextField(icon: "scope", label: "Set name", text: $name, prompt: defaultName)
                }
                Text("Runs are tracked for the whole set. Add spare sets later in Tires.")
                    .font(.glFootnote)
                    .foregroundStyle(Color.glTextSecondary)
                    .padding(.horizontal, GL.s4)
            }
            .padding(.horizontal, GL.pad)
        }
        .navigationDestination(isPresented: $showDetails) {
            TireDetailsStep(
                name: name.trimmingCharacters(in: .whitespaces).isEmpty ? defaultName : name.trimmingCharacters(in: .whitespaces),
                brand: $brand, model: $model, size: $size,
                onFinish: { dismiss() }
            )
        }
    }
}

// MARK: - Step 2

private struct TireDetailsStep: View {
    let name: String
    @Binding var brand: String
    @Binding var model: String
    @Binding var size: String
    let onFinish: () -> Void

    @Environment(AppStore.self) private var store
    @State private var showScanner = false
    @State private var askRotations = false

    var body: some View {
        GLScreen(
            title: "Tire details",
            subtitle: "Optional. Helps you tell your sets apart.",
            scrolls: false,
            leading: { GLBackButton() },
            trailing: { GLHeaderTextButton("Skip") { finish(withDetails: false) } },
            bottomBar: {
                PrimaryButton("Continue") { finish(withDetails: true) }
            }
        ) {
            VStack(spacing: GL.s16) {
                GroupedCard(dividerInset: 52) {
                    FormRowTextField(icon: "tag", label: "Brand", text: $brand, prompt: "Brand")
                    FormRowTextField(icon: "car.side", label: "Model", text: $model, prompt: "Model")
                    FormRowTextField(icon: "number", label: "Size", text: $size, prompt: "255/40R17",
                                     capitalization: .characters)
                }
                GroupedCard {
                    FormRow(icon: "camera", label: "Scan sidewall code",
                            sublabel: "Identify each tire automatically",
                            showsChevron: true, action: { showScanner = true })
                }
            }
            .padding(.horizontal, GL.pad)
        }
        .sheet(isPresented: $showScanner) {
            SidewallScannerSheet {
                brand = "Falken"; model = "RT660"; size = "255/40R17"
                GLHaptics.success()
            }
            .presentationDetents([.large])
        }
        .navigationDestination(isPresented: $askRotations) {
            TrackRotationsStep { choice in
                store.setTracksRotations(choice)
                save(withDetails: true)
                onFinish()
            }
        }
    }

    private func finish(withDetails: Bool) {
        if store.tracksRotations == nil {
            if !withDetails { brand = ""; model = ""; size = "" }
            askRotations = true
        } else {
            save(withDetails: withDetails)
            onFinish()
        }
    }

    private func save(withDetails: Bool) {
        var set = TireSet(name: name)
        if withDetails {
            set.brand = brand.trimmingCharacters(in: .whitespaces)
            set.model = model.trimmingCharacters(in: .whitespaces)
            set.size = size.trimmingCharacters(in: .whitespaces)
        }
        store.addTireSet(set)
        GLHaptics.success()
    }
}

// MARK: - Step 3

private struct TrackRotationsStep: View {
    let onChoose: (Bool) -> Void

    var body: some View {
        GLScreen(
            title: "Track tire rotations?",
            subtitle: "Rotate tires on a schedule to wear them evenly. You can change this later in Settings.",
            scrolls: false,
            leading: { GLBackButton() }
        ) {
            VStack(spacing: GL.s12) {
                choice(icon: "person", title: "Yes, track rotations",
                       subtitle: "Get reminders and a rotation history", value: true)
                choice(icon: "person.2", title: "No, just log runs",
                       subtitle: "Keep it simple: runs and tire sets only", value: false)
            }
            .padding(.horizontal, GL.pad)
        }
    }

    private func choice(icon: String, title: String, subtitle: String, value: Bool) -> some View {
        Button { onChoose(value) } label: {
            HStack(spacing: GL.s12) {
                IconTile(icon, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.glRowStrong).foregroundStyle(Color.glTextPrimary)
                    Text(subtitle).font(.glRowSub).foregroundStyle(Color.glTextSecondary)
                }
                Spacer(minLength: GL.s8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.glTextSecondary.opacity(0.6))
            }
            .padding(GL.s12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glCardBackground()
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
    }
}

// MARK: - Simulated scanner

private struct SidewallScannerSheet: View {
    let onScanned: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sweep = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: GL.s24) {
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(LinearGradient(colors: [Color(white: 0.16), Color(white: 0.07)],
                                             startPoint: .top, endPoint: .bottom))
                    Image(systemName: "tire")
                        .font(.system(size: 120, weight: .ultraLight))
                        .foregroundStyle(.white.opacity(0.18))
                    GeometryReader { geo in
                        Rectangle()
                            .fill(LinearGradient(colors: [Color.glAccent.opacity(0), Color.glAccent, Color.glAccent.opacity(0)],
                                                 startPoint: .leading, endPoint: .trailing))
                            .frame(height: 3)
                            .shadow(color: Color.glAccent.opacity(0.8), radius: 8)
                            .offset(y: sweep ? geo.size.height - 3 : 0)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(Color.glAccent.opacity(0.9), lineWidth: 2)
                }
                .frame(height: 320)
                .padding(.horizontal, GL.s24)
                Text("Scanning sidewall…")
                    .font(.glRowStrong)
                    .foregroundStyle(.white)
                Text("Hold steady over the tire's sidewall code.")
                    .font(.glRowSub)
                    .foregroundStyle(.white.opacity(0.65))
                Spacer()
            }
        }
        .task {
            if !reduceMotion {
                withAnimation(.easeInOut(duration: 0.75).repeatCount(2, autoreverses: true)) { sweep = true }
            }
            try? await Task.sleep(for: .seconds(1.5))
            onScanned()
            dismiss()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Scanning tire sidewall")
    }
}

#Preview {
    NavigationStack { AddTireSetFlow() }
        .environment(AppStore.previewEmpty)
        .environment(Router())
}
