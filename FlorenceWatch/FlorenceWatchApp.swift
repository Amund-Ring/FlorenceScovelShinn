import SwiftUI

@main
struct FlorenceWatchApp: App {
    @State private var model = WatchModel()

    var body: some Scene {
        WindowGroup {
            WatchTodayView()
                .environment(model)
        }
    }
}
