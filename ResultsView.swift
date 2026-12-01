import SwiftUI
import SwiftData

struct ResultsView: View {
    @Query private var rewards: [Reward]
    let searching: Bool
    @State private var query = ""
    @State private var date = Date()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let rows = searching ? RewardLogic.search(rewards, query: query, on: date) : RewardLogic.winners(rewards, on: date)
        Group {
            if searching {
                List(rows) { reward in RewardRow(reward: reward, showCard: true) }
                    .searchable(text: $query, prompt: "Category")
            } else {
                List(rows) { reward in RewardRow(reward: reward, showCard: true) }
            }
        }
        .navigationTitle(searching ? "Search" : "Rewards")
        .onChange(of: scenePhase) { _, phase in if phase == .active { date = Date() } }
    }
}
