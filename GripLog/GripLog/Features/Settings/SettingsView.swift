import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct SettingsView: View {
    var body: some View {
        GLScreen(title: "Settings", subtitle: "", leading: { GLCloseButton() }) {
            Text("TODO: SettingsView").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { SettingsView() }
        .environment(AppStore.preview)
        .environment(Router())
}
