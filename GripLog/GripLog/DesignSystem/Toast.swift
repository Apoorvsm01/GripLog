import SwiftUI

/// Content of a toast. Create one and assign it to a `@State var toast: ToastItem?`.
struct ToastItem: Identifiable {
    let id = UUID()
    var message: String
    var actionTitle: String?
    var action: (() -> Void)?

    init(message: String, actionTitle: String? = nil, action: (() -> Void)? = nil) {
        self.message = message; self.actionTitle = actionTitle; self.action = action
    }
}

/// The toast bar itself: "✓ Run 8 saved   Undo".
struct ToastView: View {
    let item: ToastItem
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: GL.s12) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 18))
                .foregroundStyle(.white)
            Text(item.message)
                .font(.glSubtitle)
                .foregroundStyle(.white)
            Spacer(minLength: GL.s8)
            if let title = item.actionTitle {
                Button {
                    item.action?()
                    onDismiss()
                } label: {
                    Text(title).font(.glLinkLabel()).foregroundStyle(Color.glAccentOnDark)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, GL.s16)
        .padding(.vertical, GL.s8)
        .frame(minHeight: 48)
        .background(Color.glInk, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
        .accessibilityElement(children: .contain)
    }
}

private struct ToastModifier: ViewModifier {
    @Binding var item: ToastItem?
    var duration: Duration
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let current = item {
                    ToastView(item: current) { item = nil }
                        .padding(.horizontal, GL.pad)
                        .padding(.bottom, GL.s8)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .id(current.id)
                }
            }
            .glAnimation(.smooth, value: item?.id)
            .onChange(of: item?.id) { _, new in
                // WCAG 4.1.3: announce status messages without moving focus.
                if new != nil, let message = item?.message { GLAccessibility.announce(message) }
            }
            .task(id: item?.id) {
                guard item != nil else { return }
                // WCAG 2.2.1: give assistive-technology users more time to reach "Undo".
                try? await Task.sleep(for: voiceOver ? .seconds(12) : duration)
                if !Task.isCancelled { item = nil }
            }
    }
}

extension View {
    /// Shows a toast above the bottom safe area (above the tab bar when applied inside a tab) and auto-dismisses after 4 s.
    /// `.toast(item: $toast)`; set `toast = ToastItem(message: "Run 8 saved", actionTitle: "Undo") { undo() }`.
    func toast(item: Binding<ToastItem?>, duration: Duration = .seconds(4)) -> some View {
        modifier(ToastModifier(item: item, duration: duration))
    }
}
