import SwiftUI

/// "Welcome back": Apple (dummy) sign-in or email + password.
struct SignInView: View {
    @Environment(AppStore.self) private var store

    private enum Field { case email, password }

    @State private var email = ""
    @State private var password = ""
    @State private var showReset = false
    @State private var showCarProfile = false
    @State private var signInTick = 0
    @FocusState private var focus: Field?

    private var canSignIn: Bool { email.contains("@") && !password.isEmpty }

    var body: some View {
        GLScreen(
            title: "Welcome back",
            subtitle: "Sign in to see your team's tires.",
            bottomBar: {
                PrimaryButton("Sign in") { signIn() }
                    .disabled(!canSignIn)
                    .padding(.horizontal, GL.pad)
                    .padding(.bottom, 8)
            }
        ) {
            VStack(spacing: GL.s12) {
                AppleSignInButton {
                    signInTick += 1
                    // Existing profile has a car: sign in at once. Otherwise collect it first.
                    if store.profile.carMake.isEmpty {
                        showCarProfile = true
                    } else {
                        store.signInWithAppleDummy()
                    }
                }
                .padding(.top, GL.s4)

                Text("or use email")
                    .font(.glFootnote)
                    .foregroundStyle(Color.glTextSecondary)

                GroupedCard(dividerInset: 52) {
                    FormRowTextField(icon: "envelope", label: "Email", text: $email,
                                     prompt: "you@example.com", keyboard: .emailAddress,
                                     capitalization: .never)
                        .focused($focus, equals: .email)
                        .submitLabel(.next)
                        .textContentType(.emailAddress)
                        .onSubmit { focus = .password }
                    FormRowTextField(icon: "lock", label: "Password", text: $password,
                                     prompt: "Password", isSecure: true)
                        .focused($focus, equals: .password)
                        .submitLabel(.go)
                        .textContentType(.password)
                        .onSubmit { if canSignIn { signIn() } }
                }

                TextLinkButton("Forgot password?") { showReset = true }

                NavigationLink {
                    CreateAccountView()
                } label: {
                    HStack(spacing: 4) {
                        Text("New here?").foregroundStyle(Color.glTextSecondary)
                        Text("Create account").foregroundStyle(Color.glLink).fontWeight(.semibold)
                    }
                    .font(.system(size: 15))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, GL.pad)
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationDestination(isPresented: $showCarProfile) {
            CarProfileView(isEditing: false)
        }
        .alert("Reset password", isPresented: $showReset) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("We sent a reset link to \(email.isEmpty ? "your email" : email).")
        }
        .sensoryFeedback(.success, trigger: signInTick)
    }

    private func signIn() {
        focus = nil
        signInTick += 1
        _ = store.signIn(email: email)
    }
}

#Preview {
    NavigationStack { SignInView() }
        .environment(AppStore.previewEmpty)
        .environment(Router())
}
