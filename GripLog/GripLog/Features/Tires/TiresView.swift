import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct TiresView: View {
    var body: some View {
        GLScreen(title: "Tires", subtitle: "", trailing: { TabHeaderButtons() }) {
            Text("TODO: TiresView").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { TiresView() }
        .environment(AppStore.preview)
        .environment(Router())
}
