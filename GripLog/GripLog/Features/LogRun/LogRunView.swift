import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct LogRunView: View {
    var body: some View {
        GLScreen(title: "Log a run", subtitle: "", leading: { GLCloseButton() }) {
            Text("TODO: LogRunView").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { LogRunView() }
        .environment(AppStore.preview)
        .environment(Router())
}
