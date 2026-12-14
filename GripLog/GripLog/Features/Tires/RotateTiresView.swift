import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct RotateTiresView: View {
    let setID: UUID
    var body: some View {
        GLScreen(title: "Rotate tires", leading: { GLCloseButton() }) {
            Text("TODO: RotateTiresView \(setID.uuidString)").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { RotateTiresView(setID: UUID()) }
        .environment(AppStore.preview)
        .environment(Router())
}
