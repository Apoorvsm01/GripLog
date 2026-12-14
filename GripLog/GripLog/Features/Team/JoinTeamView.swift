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
    @State private var code: String
    @State private var status: Status
    @State private var errorTick = 0
    @State private var waveTick = 0
    @State private var errorMessage: String?
    @State private var showCreate = false
    @State private var newTeamName = ""
    @State private var joinTask: Task<Void, Never>?

    /// Result of checking a full six-character code.
    enum Status { case idle, error, success }

    /// `initialCode` / `initialStatus` exist for previews of the error and success states.
    init(initialCode: String = "", initialStatus: Status = .idle) {
        _code = State(initialValue: initialCode)
        _status = State(initialValue: initialStatus)
        _errorMessage = State(initialValue: initialStatus == .error ? Self.errorText : nil)
    }

    private static let errorText = "That code didn't match. Check it and try again."

    var body: some View {
        GLScreen(
            title: "Join a team",
            subtitle: "Enter the code from your team admin.",
            leading: { GLCloseButton() },
            bottomBar: {
                VStack(spacing: 0) {
                    PrimaryButton("Join team") { evaluate() }
                        .disabled(code.count < 6 || status == .success)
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
                            .disabled(status == .success)
                            .onChange(of: code) { _, new in
                                let cleaned = String(new.uppercased().filter { $0.isLetter || $0.isNumber }.prefix(6))
                                if cleaned != new { code = cleaned; return }
                                errorMessage = nil
                                if status != .success { status = .idle }
                                if cleaned.count == 6 { evaluate() }
                            }
                            .accessibilityLabel("Team code")
                            .accessibilityValue(code.isEmpty ? "Empty" : code.map(String.init).joined(separator: " "))
                            .accessibilityHint("Six letters or numbers")
                    }
                    .keyframeAnimator(initialValue: 0.0, trigger: errorTick) { content, x in
                        content.offset(x: x)
                    } keyframes: { _ in
                        KeyframeTrack {
                            LinearKeyframe(reduceMotion ? 0 : -9, duration: 0.09)
                            LinearKeyframe(reduceMotion ? 0 : 7, duration: 0.10)
                            LinearKeyframe(reduceMotion ? 0 : -5, duration: 0.10)
                            LinearKeyframe(reduceMotion ? 0 : 3, duration: 0.07)
                            LinearKeyframe(0, duration: 0.06)
                        }
                    }
                Text(errorMessage ?? "Don't have a code? Ask your team admin, or create a new team.")
                    .font(.glFootnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(errorMessage == nil ? Color.glTextSecondary : Color.glDanger)
                    .frame(maxWidth: .infinity)
                    .contentTransition(.opacity)
                    .animation(.easeInOut(duration: 0.2), value: errorMessage)
            }
            .padding(.top, GL.s24)
        }
        .onAppear { focused = true }
        .onDisappear { joinTask?.cancel() }
        .sensoryFeedback(.error, trigger: errorTick)
        .sensoryFeedback(.success, trigger: waveTick)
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
        let active = focused && i == min(chars.count, 5) && status == .idle
        let border: Color = switch status {
        case .error: .glDanger
        case .success: .glSuccess
        case .idle: active ? .glAccentIcon : .glBorderStrong
        }
        let thick = status != .idle || active
        let pop: AnyTransition = reduceMotion
            ? .opacity
            : .asymmetric(insertion: .scale(scale: 0.3).combined(with: .offset(y: 6)).combined(with: .opacity),
                          removal: .identity)
        return ZStack {
            if i < chars.count {
                Text(String(chars[i]))
                    .font(.system(size: boxFont, weight: .semibold))
                    .foregroundStyle(Color.glTextPrimary)
                    // Success wave: each character lifts 6 pt and settles, left to right, 45 ms apart.
                    .keyframeAnimator(initialValue: 0.0, trigger: waveTick) { content, y in
                        content.offset(y: y)
                    } keyframes: { _ in
                        KeyframeTrack {
                            LinearKeyframe(0, duration: 0.001 + Double(i) * 0.045)
                            SpringKeyframe(reduceMotion ? 0 : -6, duration: 0.12, spring: .snappy)
                            SpringKeyframe(0, duration: 0.2, spring: .bouncy)
                        }
                    }
                    .transition(pop)
            }
        }
        .animation(reduceMotion ? nil : .bouncy(duration: 0.3), value: chars.count)
        .frame(width: boxWidth, height: boxHeight)
        .background(status == .success ? Color.glSuccessTint : Color.glSurface,
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(border, lineWidth: thick ? 2 : 1)
        )
        .animation(.easeInOut(duration: 0.2), value: status)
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

    /// Checks a complete code. Wrong: shake, red boxes, error text. Right: green boxes, a wave across the
    /// characters, then (after ~0.6 s) the usual dismissal.
    private func evaluate() {
        guard code.count == 6, status != .success else { return }
        if store.joinTeam(code: code) {
            status = .success
            waveTick += 1
            GLAccessibility.announce("Code accepted. Joining your team.")
            joinTask = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(600))
                if !Task.isCancelled { dismiss() }
            }
        } else {
            status = .error
            errorMessage = Self.errorText
            GLAccessibility.announce(Self.errorText)
            errorTick += 1
        }
    }
}

#Preview {
    NavigationStack { JoinTeamView() }
        .environment(AppStore.preview)
        .environment(Router())
}

#Preview("Wrong code") {
    NavigationStack { JoinTeamView(initialCode: "ABC123", initialStatus: .error) }
        .environment(AppStore.preview)
        .environment(Router())
}

#Preview("Correct code") {
    NavigationStack { JoinTeamView(initialCode: "MST482", initialStatus: .success) }
        .environment(AppStore.preview)
        .environment(Router())
}
