import SwiftUI
import SwiftData

@main
struct FlorenceScovelShinnApp: App {
    @State private var quoteStore = QuoteStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(quoteStore)
        }
        .modelContainer(container)
    }

    /// Syncs favorites and view history to the user's private iCloud database.
    /// Falls back to local-only storage if CloudKit can't be set up, so the app
    /// still launches (e.g. a build without the iCloud entitlement).
    private let container: ModelContainer = {
        let cloud = ModelConfiguration(
            cloudKitDatabase: .private("iCloud.com.amundring.florencescovelshinn")
        )
        if let container = try? ModelContainer(for: QuoteUserState.self, configurations: cloud) {
            return container
        }
        let local = ModelConfiguration(cloudKitDatabase: .none)
        return try! ModelContainer(for: QuoteUserState.self, configurations: local)
    }()
}
