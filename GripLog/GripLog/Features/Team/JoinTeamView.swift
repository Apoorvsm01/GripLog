import SwiftUI

struct JoinTeamView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool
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
                }
            }
        ) {
            VStack(spacing: GL.s12) {
                ZStack {
                    TextField("", text: $code)
                        .focused($focused)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .keyboardType(.asciiCapable)
                        .opacity(0.02)
                        .frame(width: 1, height: 1)
                        .onChange(of: code) { _, new in
                            let cleaned = String(new.uppercased().filter { $0.isLetter || $0.isNumber }.prefix(6))
                            if cleaned != new { code = cleaned }
                            errorMessage = nil
                        }
                        .accessibilityLabel("Team code")
                    boxes
                }
                .modifier(ShakeEffect(animatableData: CGFloat(shake)))
                Text(errorMessage ?? "Don't have a code? Ask your team admin, or create a new team.")
                    .font(.glFootnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(errorMessage == nil ? Color.glTextSecondary : Color.red)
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

    private var boxes: some View {
        let chars = Array(code)
        return HStack(spacing: GL.s8) {
            ForEach(0..<6, id: \.self) { i in
                let active = focused && i == min(chars.count, 5)
                Text(i < chars.count ? String(chars[i]) : "")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(Color.glTextPrimary)
                    .frame(width: 44, height: 54)
                    .glCardBackground(radius: 10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color.glAccent, lineWidth: active ? 2 : 0)
                    )
            }
        }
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
            withAnimation(.linear(duration: 0.4)) { shake += 1 }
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
