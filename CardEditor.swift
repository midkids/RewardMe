import SwiftUI
import SwiftData

struct CardEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let card: CreditCard?
    @State private var name = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form { TextField("Card name", text: $name) }
                .navigationTitle(card == nil ? "Add Card" : "Rename Card")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Save") { save() } }
                }
                .onAppear { name = card?.name ?? "" }
                .alert("Unable to save card", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                    Button("OK") { errorMessage = nil }
                } message: { Text(errorMessage ?? "") }
        }
    }

    private func save() {
        let value = RewardLogic.trimmed(name)
        guard !value.isEmpty else { errorMessage = "Enter a card name."; return }
        if let card { card.name = value } else { context.insert(CreditCard(name: value)) }
        do { try context.save(); dismiss() }
        catch { context.rollback(); errorMessage = "The card could not be saved: \(error.localizedDescription)" }
    }
}
