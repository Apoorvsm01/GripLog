import SwiftUI

// MARK: - Shared motion helpers

/// A check mark path (short stroke down-right, long stroke up-right) that fits its rect. Use with `.trim`.
struct CheckmarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + rect.width * 0.12, y: rect.minY + rect.height * 0.54))
        p.addLine(to: CGPoint(x: rect.minX + rect.width * 0.40, y: rect.minY + rect.height * 0.80))
        p.addLine(to: CGPoint(x: rect.minX + rect.width * 0.88, y: rect.minY + rect.height * 0.22))
        return p
    }
}

/// Spaces coach tips apart: remembers when the last tip was dismissed so the next one waits ~0.45 s.
@MainActor
enum CoachTipGate {
    static let gap: TimeInterval = 0.45
    private static var lastDismissal: Date?

    static func noteDismissal() { lastDismissal = .now }

    /// Seconds still to wait before a tip may appear.
    static func remainingWait() -> TimeInterval {
        guard let last = lastDismissal else { return 0 }
        let since = Date.now.timeIntervalSince(last)
        return since < gap ? gap - since : 0
    }
}

// MARK: - List entrance

/// Remembers which list screens already played their entrance this app session.
@MainActor
enum GLEntranceSession {
    private static var played: Set<String> = []

    /// True until `markPlayed(_:)` is called for this screen.
    static func shouldPlay(_ screen: String) -> Bool { !played.contains(screen) }
    static func markPlayed(_ screen: String) { played.insert(screen) }
}

private struct StaggeredEntrance: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let index: Int
    @State private var shown: Bool

    init(index: Int, isActive: Bool) {
        self.index = index
        _shown = State(initialValue: !isActive)
    }

    func body(content: Content) -> some View {
        let delay = Double(min(index, 8)) * 0.055
        content
            .animation(reduceMotion ? nil : .easeOut(duration: 0.35).delay(delay)) { $0.opacity(shown ? 1 : 0) }
            .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.8).delay(delay)) {
                $0.offset(y: shown || reduceMotion ? 0 : 14)
            }
            .onAppear { shown = true }
    }
}

extension View {
    /// Fades the view in while it rises 14 pt, staggered 55 ms per `index` (capped at 8).
    /// Pass `isActive: false` (the screen already played its entrance this session) to show it immediately.
    /// Rows that are created while `isActive` is false just use their normal insertion transition.
    func glStaggeredEntrance(index: Int, isActive: Bool) -> some View {
        modifier(StaggeredEntrance(index: index, isActive: isActive))
    }
}

extension View {
    /// Marks a list screen's entrance as played once it has finished (~1.2 s after it appears).
    func glEntranceCompletes(_ screen: String) -> some View {
        task {
            try? await Task.sleep(for: .seconds(1.2))
            if !Task.isCancelled { GLEntranceSession.markPlayed(screen) }
        }
    }
}

extension AnyTransition {
    /// New rows added after a list's entrance: fade in while sliding down from the top; removal just fades.
    static var glRowInsertion: AnyTransition {
        .asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .opacity)
    }
}
