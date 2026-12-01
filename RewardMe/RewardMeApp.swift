import SwiftUI
import SwiftData

@main
struct RewardMeApp: App {
    @State private var container: ModelContainer?
    @State private var errorMessage: String?

    var body: some Scene {
        WindowGroup {
            if let container {
                ContentView().modelContainer(container)
            } else if let errorMessage {
                VStack(spacing: 16) {
                    Text("Unable to open RewardMe").font(.headline)
                    Text(errorMessage)
                    Button("Try Again") { openStore() }
                }.padding()
            } else {
                ProgressView().task { openStore() }
            }
        }
    }

    private func openStore() {
        do {
            container = try ModelContainer(for: CreditCard.self, Reward.self, InitializationMarker.self)
            errorMessage = nil
        } catch {
            errorMessage = "The saved data could not be opened: \(error.localizedDescription)"
        }
    }
}
