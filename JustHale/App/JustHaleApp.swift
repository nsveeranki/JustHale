import SwiftUI

@main
struct JustHaleApp: App {
    @State private var store = BreathingStore()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(store)
        }
    }
}
