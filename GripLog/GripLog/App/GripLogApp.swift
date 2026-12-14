import SwiftUI

@main
struct GripLogApp: App {
    @State private var store = AppStore()

    init() {
        #if DEBUG
        // Catch colour-token regressions at launch (WCAG 2.1 AA).
        assert(ContrastAudit.failures().isEmpty, "Contrast audit failed: \(ContrastAudit.failures())")
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .tint(.glAccent)
        }
    }
}
