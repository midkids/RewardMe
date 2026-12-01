import SwiftUI
import SwiftData

struct RewardEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var allRewards: [Reward]
    let card: CreditCard
    let reward: Reward?
    @State private var category = ""
    @State private var rate = ""
    @State private var conditions = ""
    @State private var quarterly = false
    @State private var year = ""
    @State private var quarter = 1
    @State private var errorMessage: String?

    private var categories: [String] {
        var seen = Set<String>()
        return allRewards.map(\.category).sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }.filter { seen.insert(RewardLogic.key($0)).inserted }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Category") {
                    TextField("Category", text: $category)
                    if !categories.isEmpty {
                        Menu("Choose Existing Category") {
                            ForEach(categories, id: \.self) { value in Button(value) { category = value } }
                        }
                    }
                }
                Section("Reward") {
                    TextField("Percentage", text: $rate).keyboardType(.decimalPad)
                    TextField("Conditions (optional)", text: $conditions, axis: .vertical)
                    Toggle("Quarterly", isOn: $quarterly)
                        .onChange(of: quarterly) { _, value in if value && rate.isEmpty { rate = "5" } }
                    if quarterly {
                        TextField("Year", text: $year).keyboardType(.numberPad)
                        Picker("Quarter", selection: $quarter) { ForEach(1...4, id: \.self) { Text("Q\($0)").tag($0) } }
                    }
                }
            }
            .navigationTitle(reward == nil ? "Add Reward" : "Edit Reward")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() } }
            }
            .onAppear {
                if let reward {
                    category = reward.category
                    rate = NSDecimalNumber(decimal: reward.percentage).stringValue
                    conditions = reward.conditions ?? ""
                    quarterly = reward.year != nil
                    year = reward.year.map(String.init) ?? ""
                    quarter = reward.quarter ?? 1
                }
            }
            .alert("Unable to save reward", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("OK") { errorMessage = nil }
            } message: { Text(errorMessage ?? "") }
        }
    }

    private func save() {
        let entered = RewardLogic.trimmed(category)
        guard !entered.isEmpty else { errorMessage = "Enter a category."; return }
        let rateText = RewardLogic.trimmed(rate)
        let separator = Locale.current.decimalSeparator ?? "."
        let pieces = rateText.components(separatedBy: separator)
        let digits = CharacterSet(charactersIn: "0123456789")
        guard pieces.count <= 2, pieces.contains(where: { !$0.isEmpty }),
              pieces.allSatisfy({ $0.unicodeScalars.allSatisfy { digits.contains($0) } }),
              let value = Decimal(string: rateText, locale: .current), value >= 0, value <= 100 else {
            errorMessage = "Enter a percentage from 0 to 100."
            return
        }
        let selectedYear = quarterly ? Int(year) : nil
        guard !quarterly || (selectedYear != nil && (1...9999).contains(selectedYear ?? 0)) else { errorMessage = "Enter a valid year."; return }
        let selectedQuarter = quarterly ? quarter : nil
        let note = RewardLogic.trimmed(conditions)
        let canonical = categories.first { RewardLogic.key($0) == RewardLogic.key(entered) } ?? entered
        let duplicate = RewardLogic.isDuplicate(in: card.rewards, excluding: reward, category: canonical, percentage: value, conditions: note, year: selectedYear, quarter: selectedQuarter)
        guard !duplicate else { errorMessage = "This exact reward already exists for this card."; return }
        let item = reward ?? Reward(category: canonical, percentage: value, card: card)
        if reward == nil { context.insert(item) }
        item.category = canonical
        item.percentage = value
        item.conditions = note.isEmpty ? nil : note
        item.year = selectedYear
        item.quarter = selectedQuarter
        do { try context.save(); dismiss() }
        catch { context.rollback(); errorMessage = "The reward could not be saved: \(error.localizedDescription)" }
    }
}
