import SwiftUI

@main
struct SparkTrackApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(store.appearance.colorScheme)
                .task {
                    await store.bootstrap()
                }
        }
    }
}
