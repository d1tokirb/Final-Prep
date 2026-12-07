import SwiftUI

@main
struct FinalPrepApp: App {
    @State private var store = StudyStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { store.prepareForBackground() }
        }
    }
}
