import SwiftUI
import SwiftData

struct CardsView: View {
    @Environment(\.modelContext) private var context
    @Query private var cards: [CreditCard]
    @State private var showingAdd = false
    @State private var toDelete: CreditCard?
    @State private var errorMessage: String?

    var body: some View {
        List(cards.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }) { card in
            NavigationLink(card.name) { CardDetailView(card: card) }
                .swipeActions {
                    Button("Delete", role: .destructive) { toDelete = card }
                }
        }
        .navigationTitle("Credit Cards")
        .toolbar { Button("Add Card", systemImage: "plus") { showingAdd = true } }
        .sheet(isPresented: $showingAdd) { CardEditor(card: nil) }
        .confirmationDialog("Delete this card and all its rewards?", isPresented: Binding(get: { toDelete != nil }, set: { if !$0 { toDelete = nil } }), titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let card = toDelete {
                    context.delete(card)
                    do { try context.save() } catch { context.rollback(); errorMessage = "The card could not be deleted: \(error.localizedDescription)" }
                }
                toDelete = nil
            }
        }
        .alert("Unable to delete card", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK") { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
    }
}
