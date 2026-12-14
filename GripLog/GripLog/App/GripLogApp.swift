import SwiftUI

@main
struct GripLogApp: App {
    @State private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .tint(.glAccent)
        }
    }
}
