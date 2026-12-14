import SwiftUI

struct JoinTeamView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .title) private var boxWidth: CGFloat = 44
    @ScaledMetric(relativeTo: .title) private var boxHeight: CGFloat = 54
    @ScaledMetric(relativeTo: .title) private var boxFont: CGFloat = 26
    @State private var code = ""
    @State private var shake = 0
    @State private var errorMessage: String?
    @State private var showCreate = false
    @State private var newTeamName = ""

    var body: some View {
        GLScreen(
            title: "Join a team",
            subtitle: "Enter the code from your team admin.",
            leading: { GLCloseButton() },
            bottomBar: {
                VStack(spacing: 0) {
                    PrimaryButton("Join team") { join() }
                        .disabled(code.count < 6)
                    TextLinkButton("Create a new team", weight: .regular) { showCreate = true }
                        .glCollapsesWithKeyboard(.accessibilitySizes)
                }
            }
        ) {
            VStack(spacing: GL.s12) {
                // One text field labelled "Team code" sits invisibly over the six decorative boxes.
                boxes
                    .overlay {
                        TextField("Team code", text: $code)
                            .focused($focused)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .keyboardType(.asciiCapable)
                            .tint(.clear)
                            .opacity(0.02)
                            .onChange(of: code) { _, new in
                                let cleaned = String(new.uppercased().filter { $0.isLetter || $0.isNumber }.prefix(6))
                                if cleaned != new { code = cleaned }
                                errorMessage = nil
                            }
                            .accessibilityLabel("Team code")
                            .accessibilityValue(code.isEmpty ? "Empty" : code.map(String.init).joined(separator: " "))
                            .accessibilityHint("Six letters or numbers")
                    }
                    .modifier(ShakeEffect(animatableData: CGFloat(shake)))
                Text(errorMessage ?? "Don't have a code? Ask your team admin, or create a new team.")
                    .font(.glFootnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(errorMessage == nil ? Color.glTextSecondary : Color.glDanger)
                    .frame(maxWidth: .infinity)
            }
            .padding(.top, GL.s24)
        }
        .onAppear { focused = true }
        .alert("Create a new team", isPresented: $showCreate) {
            TextField("Team name", text: $newTeamName)
            Button("Cancel", role: .cancel) { newTeamName = "" }
            Button("Create") {
                store.createNewTeam(name: newTeamName)
                GLHaptics.success()
                dismiss()
            }
        } message: {
            Text("Give your team a name. You can invite drivers afterwards.")
        }
    }

    private func box(_ i: Int, _ chars: [Character]) -> some View {
        let active = focused && i == min(chars.count, 5)
        return Text(i < chars.count ? String(chars[i]) : "")
            .font(.system(size: boxFont, weight: .semibold))
            .foregroundStyle(Color.glTextPrimary)
            .frame(width: boxWidth, height: boxHeight)
            .glCardBackground(radius: 10)
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(active ? Color.glAccentIcon : Color.glBorderStrong, lineWidth: active ? 2 : 1)
            )
    }

    /// Six boxes in one row; two rows of three when the row would not fit (large text sizes).
    private var boxes: some View {
        let chars = Array(code)
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: GL.s8) {
                ForEach(0..<6, id: \.self) { box($0, chars) }
            }
            VStack(spacing: GL.s8) {
                HStack(spacing: GL.s8) { ForEach(0..<3, id: \.self) { box($0, chars) } }
                HStack(spacing: GL.s8) { ForEach(3..<6, id: \.self) { box($0, chars) } }
            }
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { focused = true }
        .accessibilityHidden(true)
    }

    private func join() {
        if store.joinTeam(code: code) {
            GLHaptics.success()
            dismiss()
        } else {
            errorMessage = "That code doesn't look right. Check it and try again."
            GLAccessibility.announce("That code doesn't look right. Check it and try again.")
            if !reduceMotion { withAnimation(.linear(duration: 0.4)) { shake += 1 } }
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
    }
}

private struct ShakeEffect: GeometryEffect {
    var animatableData: CGFloat
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 8 * sin(animatableData * .pi * 4), y: 0))
    }
}

#Preview {
    NavigationStack { JoinTeamView() }
        .environment(AppStore.preview)
        .environment(Router())
}
