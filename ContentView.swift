import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @State private var ready = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            if ready {
                List {
                    Image("RewardEmblem")
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 160)
                        .clipShape(RoundedRectangle(cornerRadius: 32))
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .accessibilityHidden(true)

                    NavigationLink("Credit Cards") { CardsView() }
                    NavigationLink("Rewards") { ResultsView(searching: false) }
                    NavigationLink("Search") { ResultsView(searching: true) }
                }.navigationTitle("Home")
            } else {
                VStack(spacing: 16) {
                    if let errorMessage {
                        Text(errorMessage)
                        Button("Try Again") { prepare() }
                    } else {
                        ProgressView()
                    }
                }.padding().navigationTitle("Home")
            }
        }
        .task { prepare() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active && ready { cleanUp() }
        }
        .alert("Unable to update rewards", isPresented: Binding(get: { ready && errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK") { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
    }

    private func prepare() {
        do { try SeedData.initialize(context) }
        catch { errorMessage = "Initial data could not be saved: \(error.localizedDescription)"; return }
        do { try SeedData.expire(context, on: Date()); errorMessage = nil; ready = true }
        catch { errorMessage = "Expired rewards could not be removed: \(error.localizedDescription)" }
    }

    private func cleanUp() {
        do { try SeedData.expire(context, on: Date()) }
        catch { errorMessage = "Expired rewards could not be removed: \(error.localizedDescription)" }
    }
}
