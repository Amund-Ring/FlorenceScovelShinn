import Combine
import CoreData
import StoreKit
import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.requestReview) private var requestReview
    @AppStorage("activeTab") private var activeTab: String = "today"
    @AppStorage("darkMode") private var darkModeOverride: String = "system"
    @AppStorage("todayStateJSON") private var todayStateJSON: String = ""
    @Query(filter: #Predicate<QuoteUserState> { $0.isFavorite }) private var favorites: [QuoteUserState]
    @State private var windowWidth: CGFloat = 0
    @State private var cornerClearance: CGFloat = 0

    var body: some View {
        TabView(selection: $activeTab) {
            TodayScreen()
                .tag("today")
                .tabItem { Label("Today", systemImage: "sun.max") }

            LibraryScreen()
                .tag("library")
                .tabItem { Label("Library", systemImage: "book") }

            SavedScreen()
                .tag("saved")
                .tabItem { Label("Saved", systemImage: activeTab == "saved" ? "star.fill" : "star") }
        }
        .environment(\.windowWidth, windowWidth)
        .environment(\.screenCornerClearance, cornerClearance)
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width + proxy.safeAreaInsets.leading + proxy.safeAreaInsets.trailing
        } action: { windowWidth = $0 }
        .onGeometryChange(for: CGFloat.self) { proxy in
            Layout.screenCornerClearance(for: proxy.safeAreaInsets)
        } action: { cornerClearance = $0 }
        .preferredColorScheme(preferredScheme)
        .tint(.primary)
        .task { QuoteUserStateDeduper.run(in: modelContext) }
        // Count days of use, and show the rating sheet when ReviewPrompt says so.
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { ReviewPrompt.shared.noteAppActive() }
        }
        .onChange(of: ReviewPrompt.shared.askToken) {
            Task {
                // Let the heart animation finish before the sheet appears.
                try? await Task.sleep(for: .seconds(1.5))
                requestReview()
            }
        }
        // Keep the Apple Watch app showing the same Today set and hearts.
        .onChange(of: todayStateJSON) { PhoneSync.shared.pushCurrentState() }
        .onChange(of: favorites.map(\.quoteId)) { PhoneSync.shared.pushCurrentState() }
        // iCloud imports arrive in bursts; merge any duplicates they create.
        .onReceive(
            NotificationCenter.default
                .publisher(for: .NSPersistentStoreRemoteChange)
                .debounce(for: .seconds(1), scheduler: RunLoop.main)
        ) { _ in
            QuoteUserStateDeduper.run(in: modelContext)
        }
    }

    private var preferredScheme: ColorScheme? {
        switch darkModeOverride {
        case "light": return .light
        case "dark":  return .dark
        default:      return nil
        }
    }
}

#Preview {
    RootView()
        .environment(QuoteStore())
}
