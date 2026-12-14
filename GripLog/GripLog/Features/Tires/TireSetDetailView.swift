import SwiftUI

/// STUB: replace the body, keep the type name and initializer.
struct TireSetDetailView: View {
    let setID: UUID
    var body: some View {
        GLScreen(title: "Tire set", leading: { GLBackButton() }) {
            Text("TODO: TireSetDetailView \(setID.uuidString)").foregroundStyle(Color.glTextSecondary)
        }
    }
}

#Preview {
    NavigationStack { TireSetDetailView(setID: UUID()) }
        .environment(AppStore.preview)
        .environment(Router())
}
