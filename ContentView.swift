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

struct RewardRow: View {
    let reward: Reward
    let showCard: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(reward.category).font(.headline)
            if showCard { Text(reward.card?.name ?? "") }
            Text("\(reward.percentage.formatted())%")
            if let conditions = reward.conditions, !conditions.isEmpty { Text(conditions).font(.subheadline) }
            if !showCard, let year = reward.year, let quarter = reward.quarter { Text("\(year) Q\(quarter)").font(.caption) }
        }.foregroundStyle(.primary)
    }
}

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
