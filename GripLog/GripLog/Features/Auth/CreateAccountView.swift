import SwiftUI

/// Name / email / password step of sign-up. Continues to the car profile.
struct CreateAccountView: View {
    @Environment(AppStore.self) private var store

    private enum Field { case name, email, password }

    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var showCarProfile = false
    @State private var didAttempt = false
    @State private var tick = 0
    @FocusState private var focus: Field?

    private var nameOK: Bool { !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private var emailOK: Bool { email.contains("@") && email.contains(".") }
    private var passwordOK: Bool { password.count >= 6 }
    private var isValid: Bool { nameOK && emailOK && passwordOK }

    private var problem: String? {
        guard didAttempt else { return nil }
        if !nameOK { return "Enter your name." }
        if !emailOK { return "Enter a valid email address." }
        if !passwordOK { return "Password needs at least 6 characters." }
        return nil
    }

    var body: some View {
        GLScreen(
            title: "Create account",
            subtitle: "Your team sees your logs under this name.",
            leading: { GLBackButton() },
            bottomBar: {
                VStack(spacing: 12) {
                    PrimaryButton("Continue") { submit() }
                    Text("By continuing you agree to the Terms and Privacy Policy.")
                        .font(.glStatLabel)
                        .foregroundStyle(Color.glTextSecondary)
                        .multilineTextAlignment(.center)
                        .glCollapsesWithKeyboard(.accessibilitySizes)
                }
                .padding(.bottom, 8)
            }
        ) {
            VStack(spacing: GL.s16) {
                LabeledField("Name", text: $name, prompt: "Full name", capitalization: .words)
                    .focused($focus, equals: .name)
                    .submitLabel(.next)
                    .textContentType(.name)
                    .onSubmit { focus = .email }
                LabeledField("Email", text: $email, prompt: "you@example.com",
                             keyboard: .emailAddress, capitalization: .never)
                    .focused($focus, equals: .email)
                    .submitLabel(.next)
                    .textContentType(.emailAddress)
                    .onSubmit { focus = .password }
                LabeledField("Password", text: $password, prompt: "At least 6 characters", isSecure: true)
                    .focused($focus, equals: .password)
                    .submitLabel(.continue)
                    .textContentType(.newPassword)
                    .onSubmit { submit() }

                if let problem {
                    Text(problem)
                        .accessibilityLabel("Error: \(problem)")
                        .font(.glFootnote)
                        .foregroundStyle(Color.glDanger)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.leading, 4)
                        .transition(.opacity)
                }
            }
            .padding(.top, GL.s12)
            .glAnimation(.smooth, value: problem)
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationDestination(isPresented: $showCarProfile) {
            CarProfileView(isEditing: false)
        }
        .sensoryFeedback(.success, trigger: tick)
        .onChange(of: problem) { _, new in
            if let new { GLAccessibility.announce(new) }
        }
    }

    private func submit() {
        didAttempt = true
        guard isValid else { return }
        focus = nil
        tick += 1
        store.createAccount(name: name, email: email)
        showCarProfile = true
    }
}

#Preview {
    NavigationStack { CreateAccountView() }
        .environment(AppStore.previewEmpty)
        .environment(Router())
}
