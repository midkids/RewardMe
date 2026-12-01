import Foundation
import SwiftData
import Testing
@testable import RewardMe

@MainActor
struct RewardMeTests {
    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    private func container() throws -> ModelContainer {
        let schema = Schema([CreditCard.self, Reward.self, InitializationMarker.self])
        return try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
    }

    @Test func quarterBoundaries() {
        let reward = Reward(category: "Restaurants", percentage: 5, year: 2026, quarter: 4)
        #expect(RewardLogic.isActive(reward, on: date(2026, 12, 31)))
        #expect(!RewardLogic.isExpired(reward, on: date(2026, 12, 31)))
        #expect(RewardLogic.isExpired(reward, on: date(2027, 1, 1)))
        let q1 = Reward(category: "Gas", percentage: 5, year: 2027, quarter: 1)
        #expect(RewardLogic.isExpired(q1, on: date(2027, 4, 1)))
        #expect(RewardLogic.isExpired(q1, on: date(2027, 10, 1)))
        #expect(!RewardLogic.isExpired(Reward(category: "Future", percentage: 5, year: 2028, quarter: 1), on: date(2027, 10, 1)))
        #expect(!RewardLogic.isExpired(Reward(category: "Ongoing", percentage: 5), on: date(2027, 10, 1)))
    }

    @Test func seedAndExpiration() throws {
        let container = try container()
        let context = ModelContext(container)
        try SeedData.initialize(context)
        try SeedData.initialize(context)
        #expect(try context.fetch(FetchDescriptor<CreditCard>()).count == 11)
        let rewards = try context.fetch(FetchDescriptor<Reward>())
        #expect(rewards.count == 38)
        #expect(rewards.filter { $0.year == nil }.count == 30)
        #expect(rewards.filter { $0.year == 2026 && $0.quarter == 4 }.count == 8)
        #expect(rewards.contains { $0.category == "All purchases" && $0.percentage == Decimal(string: "1.5") && $0.card?.name == "OnePay" })
        try SeedData.expire(context, on: date(2027, 1, 1))
        #expect(try context.fetch(FetchDescriptor<Reward>()).count == 30)
        for card in try context.fetch(FetchDescriptor<CreditCard>()) { context.delete(card) }
        try context.save()
        try SeedData.initialize(context)
        #expect(try context.fetch(FetchDescriptor<CreditCard>()).isEmpty)
    }

    @Test func failedSeedCanRetry() throws {
        enum SimulatedFailure: Error { case failure }
        let container = try container()
        let context = ModelContext(container)
        #expect(throws: SimulatedFailure.self) {
            try SeedData.initialize(context) { throw SimulatedFailure.failure }
        }
        #expect(try context.fetch(FetchDescriptor<CreditCard>()).isEmpty)
        #expect(try context.fetch(FetchDescriptor<Reward>()).isEmpty)
        #expect(try context.fetch(FetchDescriptor<InitializationMarker>()).isEmpty)
        try SeedData.initialize(context)
        #expect(try context.fetch(FetchDescriptor<Reward>()).count == 38)
        #expect(try context.fetch(FetchDescriptor<InitializationMarker>()).count == 1)
    }

    @Test func expirationRetainsCurrentFutureAndOngoing() throws {
        let container = try container()
        let context = ModelContext(container)
        let card = CreditCard(name: "Test")
        context.insert(card)
        for (name, year, quarter) in [("Old", 2026, 4), ("Missed", 2027, 1), ("Current", 2027, 4), ("Future", 2028, 1)] {
            context.insert(Reward(category: name, percentage: 5, year: year, quarter: quarter, card: card))
        }
        context.insert(Reward(category: "Ongoing", percentage: 1, card: card))
        try context.save()
        try SeedData.expire(context, on: date(2027, 10, 1))
        let categories = Set(try context.fetch(FetchDescriptor<Reward>()).map(\.category))
        #expect(categories == Set(["Current", "Future", "Ongoing"]))
    }

    @Test func cascadeDeletion() throws {
        let container = try container()
        let context = ModelContext(container)
        let card = CreditCard(name: "Test")
        context.insert(card)
        context.insert(Reward(category: "Gas", percentage: 5, card: card))
        try context.save()
        context.delete(card)
        try context.save()
        #expect(try context.fetch(FetchDescriptor<Reward>()).isEmpty)
    }

    @Test func duplicateRules() {
        let existing = Reward(category: "Gas", percentage: 5, conditions: "Online", year: 2027, quarter: 1)
        let rewards = [existing]
        #expect(RewardLogic.isDuplicate(in: rewards, excluding: nil, category: " GAS ", percentage: 5, conditions: "Online", year: 2027, quarter: 1))
        #expect(!RewardLogic.isDuplicate(in: rewards, excluding: existing, category: "Gas", percentage: 5, conditions: "Online", year: 2027, quarter: 1))
        #expect(!RewardLogic.isDuplicate(in: rewards, excluding: nil, category: "Gas", percentage: 4, conditions: "Online", year: 2027, quarter: 1))
        #expect(!RewardLogic.isDuplicate(in: rewards, excluding: nil, category: "Gas", percentage: 5, conditions: "In store", year: 2027, quarter: 1))
        #expect(!RewardLogic.isDuplicate(in: rewards, excluding: nil, category: "Gas", percentage: 5, conditions: "Online", year: nil, quarter: nil))
    }

    @Test func decimalSurvivesReopening() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension("store")
        defer {
            for suffix in ["", "-shm", "-wal"] { try? FileManager.default.removeItem(atPath: url.path + suffix) }
        }
        let schema = Schema([CreditCard.self, Reward.self, InitializationMarker.self])
        let config = ModelConfiguration(schema: schema, url: url)
        do {
            let container = try ModelContainer(for: schema, configurations: [config])
            let context = ModelContext(container)
            let card = CreditCard(name: "Test")
            context.insert(card)
            context.insert(Reward(category: "Purchases", percentage: Decimal(string: "1.5")!, card: card))
            try context.save()
        }
        let reopened = try ModelContainer(for: schema, configurations: [config])
        let rewards = try ModelContext(reopened).fetch(FetchDescriptor<Reward>())
        #expect(rewards.count == 1)
        #expect(rewards.first?.percentage == Decimal(string: "1.5"))
    }

    @Test func winnersAndSearch() throws {
        let container = try container()
        let context = ModelContext(container)
        try SeedData.initialize(context)
        let rewards = try context.fetch(FetchDescriptor<Reward>())
        let now = date(2026, 11, 30)
        let winners = RewardLogic.winners(rewards, on: now)
        let restaurants = winners.filter { $0.category == "Restaurants" }
        #expect(restaurants.count == 3)
        #expect(restaurants.allSatisfy { $0.percentage == 5 })
        let gas = RewardLogic.search(rewards, query: "GAS", on: now)
        #expect(gas.map(\.percentage) == [5, 3, 2])
        #expect(RewardLogic.search(rewards, query: "  ", on: now).isEmpty)
        #expect(RewardLogic.search(rewards, query: "unmatched", on: now).isEmpty)
    }
}
