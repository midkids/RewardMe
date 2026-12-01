import SwiftUI
import SwiftData

struct CardDetailView: View {
    @Environment(\.modelContext) private var context
    let card: CreditCard
    @State private var adding = false
    @State private var editing: Reward?
    @State private var renaming = false
    @State private var errorMessage: String?

    var body: some View {
        List {
            ForEach(RewardLogic.sorted(card.rewards)) { reward in
                Button { editing = reward } label: { RewardRow(reward: reward, showCard: false) }
                    .swipeActions {
                        Button("Delete", role: .destructive) {
                            context.delete(reward)
                            do { try context.save() } catch { context.rollback(); errorMessage = "The reward could not be deleted: \(error.localizedDescription)" }
                        }
                    }
            }
        }
        .navigationTitle(card.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) { Button("Add Reward", systemImage: "plus") { adding = true } }
            ToolbarItem(placement: .secondaryAction) { Button("Rename Card") { renaming = true } }
        }
        .sheet(isPresented: $adding) { RewardEditor(card: card, reward: nil) }
        .sheet(item: $editing) { RewardEditor(card: card, reward: $0) }
        .sheet(isPresented: $renaming) { CardEditor(card: card) }
        .alert("Unable to delete reward", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK") { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
    }
}
