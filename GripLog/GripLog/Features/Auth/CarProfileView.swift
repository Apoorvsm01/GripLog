import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct CarProfileView: View {
    var isEditing: Bool
    var body: some View {
        GLScreen(title: "Your car", subtitle: "This is how teammates see you.", leading: { GLBackButton() }) {
            Text("TODO: CarProfileView isEditing=\(isEditing ? "true" : "false")").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { CarProfileView(isEditing: false) }
        .environment(AppStore.preview)
        .environment(Router())
}
