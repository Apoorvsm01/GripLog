import SwiftUI

// MARK: - Buttons

/// Capsule primary button style: opaque accent fill, dark label, at least 50pt tall.
/// Disabled is a solid muted fill (never translucent) so content behind a pinned bar can't show through.
struct GLPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.glRow)
            .multilineTextAlignment(.center)
            .foregroundStyle(isEnabled ? Color.glTextOnAccent : Color.glButtonLabelDisabled)
            .frame(maxWidth: .infinity)
            .frame(minHeight: GL.buttonHeight)
            .background {
                Capsule().fill(isEnabled ? Color.glButtonFill : Color.glButtonFillDisabled)
                if configuration.isPressed && isEnabled {
                    Capsule().fill(Color.black.opacity(0.1))
                }
            }
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .glAnimation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

/// Full-width capsule call-to-action. `PrimaryButton("Save set") { ... }`. Use `.disabled(_:)` for the opaque muted state.
struct PrimaryButton: View {
    let title: String
    var systemImage: String?
    let action: () -> Void

    init(_ title: String, systemImage: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage { Image(systemName: systemImage) }
                Text(title)
            }
        }
        .buttonStyle(GLPrimaryButtonStyle())
    }
}

/// Burnt-orange text button ("Skip", "Not now", "Add a set", "Join with a code").
struct TextLinkButton: View {
    let title: String
    var weight: Font.Weight = .semibold
    var alignment: Alignment = .center
    let action: () -> Void

    init(_ title: String, weight: Font.Weight = .semibold, alignment: Alignment = .center, action: @escaping () -> Void) {
        self.title = title
        self.weight = weight
        self.alignment = alignment
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.glLinkLabel(weight))
                .foregroundStyle(Color.glLink)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: alignment)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Dummy "Sign in with Apple" button (no AuthenticationServices). Dark ink rounded rect.
struct AppleSignInButton: View {
    var title: String = "Sign in with Apple"
    let action: () -> Void
    init(title: String = "Sign in with Apple", action: @escaping () -> Void) {
        self.title = title; self.action = action
    }
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "apple.logo")
                Text(title).fontWeight(.semibold)
            }
            .font(.glRow)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: GL.buttonHeight - 6)
            .background(Color.glInk, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Icon tile & grouped card

/// 28pt rounded accent-soft tile with an accent SF Symbol.
struct IconTile: View {
    let systemName: String
    var size: CGFloat = GL.iconTile
    init(_ systemName: String, size: CGFloat = GL.iconTile) {
        self.systemName = systemName; self.size = size
    }
    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.5, weight: .medium))
            .foregroundStyle(Color.glAccentIcon)
            .frame(width: size, height: size)
            .background(Color.glAccentSoft, in: RoundedRectangle(cornerRadius: GL.tileRadius, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// White rounded container that places hairline dividers between its child rows.
/// Children can be any views (`FormRow`, `ChecklistRow`, custom). `GroupedCard { FormRow(...); FormRow(...) }`
struct GroupedCard<Content: View>: View {
    var dividerInset: CGFloat = 0
    @ViewBuilder var content: Content

    init(dividerInset: CGFloat = 0, @ViewBuilder content: () -> Content) {
        self.dividerInset = dividerInset
        self.content = content()
    }

    var body: some View {
        Group(subviews: content) { subviews in
            VStack(spacing: 0) {
                ForEach(subviews) { subview in
                    subview
                    if subview.id != subviews.last?.id {
                        Rectangle()
                            .fill(Color.glDivider)
                            .frame(height: 0.5)
                            .padding(.leading, dividerInset)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .glCardBackground()
    }
}

// MARK: - FormRow

/// One row inside a `GroupedCard`: optional icon tile, label (+ optional sub-label), trailing view, optional chevron.
/// Pass `action` to make the whole row tappable.
struct FormRow<Trailing: View>: View {
    var icon: String?
    let label: String
    var sublabel: String?
    var showsChevron: Bool
    var labelColor: Color
    var action: (() -> Void)?
    let trailing: Trailing

    init(
        icon: String? = nil,
        label: String,
        sublabel: String? = nil,
        showsChevron: Bool = false,
        labelColor: Color = .glTextPrimary,
        action: (() -> Void)? = nil,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.icon = icon
        self.label = label
        self.sublabel = sublabel
        self.showsChevron = showsChevron
        self.labelColor = labelColor
        self.action = action
        self.trailing = trailing()
    }

    var body: some View {
        if let action {
            Button(action: action) { rowBody }
                .buttonStyle(RowPressStyle())
        } else {
            rowBody
        }
    }

    @Environment(\.dynamicTypeSize) private var typeSize

    private var labelBlock: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.glRow).foregroundStyle(labelColor)
            if let sublabel {
                Text(sublabel).font(.glRowSub).foregroundStyle(Color.glTextSecondary)
            }
        }
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Color.glTextSecondary.opacity(0.75))
            .accessibilityHidden(true)
    }

    @ViewBuilder private var rowContent: some View {
        if typeSize.isAccessibilitySize {
            // Accessibility sizes: label on top, value / control underneath, nothing squeezed.
            VStack(alignment: .leading, spacing: GL.s8) {
                HStack(spacing: GL.s12) {
                    if let icon { IconTile(icon) }
                    labelBlock
                    Spacer(minLength: GL.s8)
                    if showsChevron { chevron }
                }
                trailing
                    .padding(.leading, icon == nil ? 0 : GL.iconTile + GL.s12)
            }
        } else {
            HStack(spacing: GL.s12) {
                if let icon { IconTile(icon) }
                labelBlock
                Spacer(minLength: GL.s8)
                trailing
                if showsChevron { chevron }
            }
        }
    }

    private var rowBody: some View {
        rowContent
        .padding(.horizontal, GL.s12)
        .padding(.vertical, GL.s8)
        .frame(minHeight: GL.rowMinHeight)
        .contentShape(Rectangle())
    }
}

extension FormRow where Trailing == Text {
    /// Text-valued row: `FormRow(icon: "tag", label: "Brand", value: "Falken", showsChevron: true) { }`
    init(
        icon: String? = nil,
        label: String,
        sublabel: String? = nil,
        value: String,
        showsChevron: Bool = false,
        labelColor: Color = .glTextPrimary,
        action: (() -> Void)? = nil
    ) {
        self.init(icon: icon, label: label, sublabel: sublabel, showsChevron: showsChevron,
                  labelColor: labelColor, action: action) {
            Text(value).font(.glValue).foregroundStyle(Color.glTextSecondary)
        }
    }
}

extension FormRow where Trailing == EmptyView {
    /// Label-only row (e.g. "Sign out", "Scan sidewall code").
    init(
        icon: String? = nil,
        label: String,
        sublabel: String? = nil,
        showsChevron: Bool = false,
        labelColor: Color = .glTextPrimary,
        action: (() -> Void)? = nil
    ) {
        self.init(icon: icon, label: label, sublabel: sublabel, showsChevron: showsChevron,
                  labelColor: labelColor, action: action) { EmptyView() }
    }
}

/// Subtle pressed highlight for tappable rows.
struct RowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? Color.black.opacity(0.05) : .clear)
    }
}

/// Row with a right-aligned inline `TextField` (or `SecureField`).
struct FormRowTextField: View {
    var icon: String?
    let label: String
    @Binding var text: String
    var prompt: String = ""
    var isSecure: Bool = false
    var keyboard: UIKeyboardType = .default
    var capitalization: TextInputAutocapitalization = .sentences

    init(icon: String? = nil, label: String, text: Binding<String>, prompt: String = "",
         isSecure: Bool = false, keyboard: UIKeyboardType = .default,
         capitalization: TextInputAutocapitalization = .sentences) {
        self.icon = icon; self.label = label; self._text = text; self.prompt = prompt
        self.isSecure = isSecure; self.keyboard = keyboard; self.capitalization = capitalization
    }

    var body: some View {
        FormRow(icon: icon, label: label) {
            Group {
                if isSecure {
                    SecureField(label, text: $text, prompt: Text(prompt).foregroundStyle(Color.glPlaceholder))
                } else {
                    TextField(label, text: $text, prompt: Text(prompt).foregroundStyle(Color.glPlaceholder))
                        .keyboardType(keyboard)
                        .textInputAutocapitalization(capitalization)
                        .autocorrectionDisabled(keyboard == .emailAddress)
                }
            }
            .multilineTextAlignment(.trailing)
            .font(.glValue)
            .foregroundStyle(Color.glTextPrimary)
            .frame(minWidth: 80)
        }
    }
}

/// Row with a trailing accent-tinted `Toggle`.
struct FormRowToggle: View {
    var icon: String?
    let label: String
    @Binding var isOn: Bool
    init(icon: String? = nil, label: String, isOn: Binding<Bool>) {
        self.icon = icon; self.label = label; self._isOn = isOn
    }
    var body: some View {
        FormRow(icon: icon, label: label) {
            Toggle(label, isOn: $isOn).labelsHidden().tint(.glAccent)
        }
    }
}

/// Standalone white rounded text field (label above, as on Create account): `LabeledField("Name", text: $name)`.
struct LabeledField: View {
    let title: String
    @Binding var text: String
    var prompt: String = ""
    var isSecure: Bool = false
    var keyboard: UIKeyboardType = .default
    var capitalization: TextInputAutocapitalization = .sentences

    init(_ title: String, text: Binding<String>, prompt: String = "", isSecure: Bool = false,
         keyboard: UIKeyboardType = .default, capitalization: TextInputAutocapitalization = .sentences) {
        self.title = title; self._text = text; self.prompt = prompt; self.isSecure = isSecure
        self.keyboard = keyboard; self.capitalization = capitalization
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.glFootnote).foregroundStyle(Color.glTextSecondary).padding(.leading, 4)
                .accessibilityHidden(true) // the field itself is labelled with the same text
            Group {
                if isSecure { SecureField(title, text: $text, prompt: Text(prompt).foregroundStyle(Color.glPlaceholder)) }
                else {
                    TextField(title, text: $text, prompt: Text(prompt).foregroundStyle(Color.glPlaceholder))
                        .keyboardType(keyboard)
                        .textInputAutocapitalization(capitalization)
                        .autocorrectionDisabled(keyboard == .emailAddress)
                }
            }
            .font(.glRow)
            .foregroundStyle(Color.glTextPrimary)
            .padding(.horizontal, GL.s16)
            .frame(minHeight: 46)
            .glCardBackground(radius: 14)
        }
    }
}

// MARK: - Stats

/// White tile with icon, small label and big number. Put 2 or 3 in a `StatTileRow { }`.
struct StatTile: View {
    let icon: String
    let label: String
    let value: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            IconTile(icon)
            Text(label).font(.glStatLabel).foregroundStyle(Color.glTextSecondary).padding(.top, 4)
            Text(value).font(.glStatNumber).foregroundStyle(Color.glTextPrimary)
                .contentTransition(reduceMotion ? .opacity : .numericText())
                .animation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth, value: value)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(GL.s12)
        .glCardBackground(radius: 16)
        .accessibilityElement(children: .combine)
    }
}

/// Horizontal row of `StatTile`s that stacks vertically at accessibility text sizes so nothing clips.
struct StatTileRow<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ViewBuilder var content: Content
    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(spacing: 8) { content }
        } else {
            HStack(spacing: 8) { content }
        }
    }
}

// MARK: - Captions, empty state, checklist

/// Uppercase 13pt semibold secondary caption above a group ("CHANGES", "NOTIFICATIONS").
struct SectionCaption: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.glCaption)
            .textCase(.uppercase)
            .foregroundStyle(Color.glTextSecondary)
            .padding(.leading, GL.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Centered empty state with an accent outline symbol, title and message.
struct EmptyState: View {
    let symbol: String
    let title: String
    let message: String
    var body: some View {
        VStack(spacing: GL.s8) {
            Image(systemName: symbol)
                .symbolVariant(.none) // tab content inherits `.fill`; the design uses outline
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(Color.glAccentIcon)
                .accessibilityHidden(true)
                .padding(.bottom, GL.s4)
            Text(title).font(.glEmptyTitle).foregroundStyle(Color.glTextPrimary)
            Text(message)
                .font(.glRow)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.glTextSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, GL.s24)
        .padding(.horizontal, GL.s24)
        .accessibilityElement(children: .combine)
    }
}

/// Checklist row: circle (outline when open, filled check when done), title, subtitle. Tappable with `action`.
struct ChecklistRow: View {
    let title: String
    var subtitle: String?
    var isDone: Bool
    var action: (() -> Void)?

    init(title: String, subtitle: String? = nil, isDone: Bool, action: (() -> Void)? = nil) {
        self.title = title; self.subtitle = subtitle; self.isDone = isDone; self.action = action
    }

    var body: some View {
        if let action {
            Button(action: action) { rowBody }.buttonStyle(RowPressStyle())
        } else {
            rowBody
        }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Outline circle that fills with the accent, pops 1.15 → 1 and draws a white check mark when `isDone` turns true.
    private var checkCircle: some View {
        ZStack {
            Circle().strokeBorder(Color.glAccentIcon, lineWidth: 1.5)
            Circle().fill(Color.glAccentIcon)
                .scaleEffect(reduceMotion || isDone ? 1 : 0.2)
                .opacity(isDone ? 1 : 0)
                .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.35, dampingFraction: 0.7),
                           value: isDone)
            CheckmarkShape()
                .trim(from: 0, to: isDone ? 1 : 0)
                .stroke(Color.white, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                .frame(width: 12, height: 12)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.3).delay(0.15), value: isDone)
        }
        .frame(width: 22, height: 22)
        .keyframeAnimator(initialValue: 1.0, trigger: isDone) { content, scale in
            content.scaleEffect(scale)
        } keyframes: { _ in
            SpringKeyframe(reduceMotion || !isDone ? 1 : 1.15, duration: 0.18, spring: .bouncy)
            SpringKeyframe(1, duration: 0.35, spring: .bouncy)
        }
        .accessibilityHidden(true)
    }

    private var rowBody: some View {
        HStack(spacing: GL.s12) {
            checkCircle
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.medium))
                    .foregroundStyle(isDone ? Color.glTextSecondary : Color.glTextPrimary)
                    .animation(.easeInOut(duration: reduceMotion ? 0.2 : 0.3), value: isDone)
                    .strikethrough(isDone, color: Color.glTextSecondary)
                if let subtitle {
                    Text(subtitle).font(.glRowSub).foregroundStyle(Color.glTextSecondary)
                }
            }
            Spacer(minLength: 0)
            if action != nil && !isDone {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.glTextSecondary.opacity(0.75))
            }
        }
        .padding(.horizontal, GL.s12)
        .padding(.vertical, GL.s8)
        .frame(minHeight: 48)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityValue(isDone ? "Done" : "Not done")
        .accessibilityAddTraits(isDone ? .isSelected : [])
    }
}

/// Thin capsule progress bar (0...1), used in "Finish setup".
struct GLProgressBar: View {
    var value: Double
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.black.opacity(0.1))
                Capsule().fill(Color.glAccentIcon)
                    .frame(width: max(0, min(1, value)) * geo.size.width)
                    .glAnimation(.spring(response: 0.5, dampingFraction: 0.78), value: value)
            }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
    }
}

// MARK: - Segmented pills

/// Custom pill segmented control with a white sliding thumb on a grey track.
/// `SegmentedPills(selection: $kind, options: RunKind.allCases) { $0.title }`
struct SegmentedPills<Option: Hashable>: View {
    @Binding var selection: Option
    let options: [Option]
    let title: (Option) -> String
    @Namespace private var thumb
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(selection: Binding<Option>, options: [Option], title: @escaping (Option) -> String) {
        self._selection = selection
        self.options = options
        self.title = title
    }

    private var stacked: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        let pills = ForEach(options, id: \.self) { option in pill(option) }
        Group {
            if stacked {
                VStack(spacing: 0) { pills }
                    .padding(2)
                    .background(Color(hex: 0x767680, opacity: 0.14), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            } else {
                HStack(spacing: 0) { pills }
                    .padding(2)
                    .background(Color(hex: 0x767680, opacity: 0.14), in: Capsule())
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func pill(_ option: Option) -> some View {
        let selected = option == selection
        return Button {
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) { selection = option }
            GLHaptics.tap()
        } label: {
            Text(title(option))
                .font(.subheadline.weight(selected ? .semibold : .regular))
                .foregroundStyle(Color.glTextPrimary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 40)
                .padding(.horizontal, 4)
                .background {
                    if selected {
                        Capsule().fill(Color.white)
                            .shadow(color: .black.opacity(0.12), radius: 3, y: 1)
                            .matchedGeometryEffect(id: "thumb", in: thumb)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - Gallery

#Preview("Components gallery") {
    struct Gallery: View {
        @State private var text = "Falken"
        @State private var isOn = true
        @State private var kind: RunKind = .race
        @State private var pattern: RotationPattern = .cross
        var body: some View {
            GLScreen(
                title: "Gallery",
                subtitle: "Every DesignSystem component",
                leading: { GLBackButton() },
                trailing: { TabHeaderButtons() },
                bottomBar: { PrimaryButton("Primary button") {} }
            ) {
                VStack(spacing: GL.s16) {
                    CarDiagramCard(status: "Rotation due for Set 1 · 12 runs", highlighted: [.rl], onStatusTap: {})
                    StatTileRow {
                        StatTile(icon: "flag", label: "Race Laps", value: "5")
                        StatTile(icon: "arrow.triangle.2.circlepath", label: "Laps", value: "13")
                        StatTile(icon: "arrow.clockwise", label: "Last Rotated", value: "Dec 5")
                    }
                    SegmentedPills(selection: $kind, options: RunKind.allCases) { $0.title }
                    SegmentedPills(selection: $pattern, options: RotationPattern.allCases) { $0.title }
                    SectionCaption("Form rows")
                    GroupedCard {
                        FormRow(icon: "tag", label: "Brand", value: "Falken", showsChevron: true) {}
                        FormRowTextField(icon: "car.side", label: "Model", text: $text, prompt: "Model")
                        FormRowToggle(icon: "bell", label: "Reminders", isOn: $isOn)
                        FormRow(icon: "camera", label: "Scan sidewall code", sublabel: "Identify each tire", showsChevron: true) {}
                        FormRow(icon: "rectangle.portrait.and.arrow.right", label: "Sign out", labelColor: .glLink) {}
                    }
                    SectionCaption("Finish setup")
                    GroupedCard {
                        GLProgressBar(value: 1.0 / 3).padding(GL.s12)
                        ChecklistRow(title: "Add your tire set", subtitle: "Start logging runs", isDone: true)
                        ChecklistRow(title: "Invite your team", subtitle: "Share a code with your drivers", isDone: false) {}
                    }
                    LabeledField("Name", text: $text)
                    AppleSignInButton {}
                    TextLinkButton("Add a set") {}
                    EmptyState(symbol: "tire", title: "No tire sets yet", message: "Add your first set to start logging.")
                    CoachTooltip(title: "Log your first run", message: "Tap here after each heat.", arrowEdge: .top) {}
                    ToastView(item: ToastItem(message: "Run 8 saved", actionTitle: "Undo", action: {}), onDismiss: {})
                }
            }
        }
    }
    return Gallery()
        .environment(Router())
        .environment(AppStore.preview)
}
