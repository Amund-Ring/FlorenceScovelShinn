import SwiftUI
import SwiftData
import os

@main
struct FlorenceScovelShinnApp: App {
    @State private var quoteStore = QuoteStore()

    init() {
        // Started here, not in a view, so heart taps queued on the watch are
        // applied even when iOS launches the app in the background.
        PhoneSync.shared.start(container: container)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(quoteStore)
        }
        .modelContainer(container)
    }

    /// Syncs favorites and view history to the user's private iCloud database.
    /// Each step falls back to something simpler so the app always launches:
    /// iCloud → on-device only → in-memory (nothing saved this session).
    private let container: ModelContainer = {
        let log = Logger(subsystem: "com.amundring.florencescovelshinn", category: "storage")

        do {
            let cloud = ModelConfiguration(
                cloudKitDatabase: .private("iCloud.com.amundring.florencescovelshinn")
            )
            return try ModelContainer(for: QuoteUserState.self, configurations: cloud)
        } catch {
            log.error("iCloud store failed, using on-device store: \(error, privacy: .public)")
        }

        do {
            let local = ModelConfiguration(cloudKitDatabase: .none)
            return try ModelContainer(for: QuoteUserState.self, configurations: local)
        } catch {
            log.error("On-device store failed, using in-memory store: \(error, privacy: .public)")
        }

        // An in-memory store has no file or account to fail on.
        let memory = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return try! ModelContainer(for: QuoteUserState.self, configurations: memory)
    }()
}
