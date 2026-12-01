import Foundation
import SwiftData

@Model
final class CreditCard {
    var name: String
    @Relationship(deleteRule: .cascade, inverse: \Reward.card) var rewards: [Reward] = []
    init(name: String) { self.name = name }
}

@Model
final class Reward {
    var category: String
    var percentage: Decimal
    var conditions: String?
    var year: Int?
    var quarter: Int?
    var card: CreditCard?

    init(category: String, percentage: Decimal, conditions: String? = nil, year: Int? = nil, quarter: Int? = nil, card: CreditCard? = nil) {
        self.category = category
        self.percentage = percentage
        self.conditions = conditions
        self.year = year
        self.quarter = quarter
        self.card = card
    }
}

@Model
final class InitializationMarker {
    var key: String
    init() { key = "initial-seed-v1" }
}

enum RewardLogic {
    static func trimmed(_ value: String) -> String { value.trimmingCharacters(in: .whitespacesAndNewlines) }
    static func key(_ value: String) -> String { trimmed(value).lowercased() }
    static func period(on date: Date, timeZone: TimeZone = .current) -> (Int, Int) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month], from: date)
        return (parts.year ?? 1, ((parts.month ?? 1) - 1) / 3 + 1)
    }
    static func isActive(_ reward: Reward, on date: Date) -> Bool {
        guard let year = reward.year, let quarter = reward.quarter else { return reward.year == nil && reward.quarter == nil }
        let current = period(on: date)
        return year == current.0 && quarter == current.1
    }
    static func isExpired(_ reward: Reward, on date: Date) -> Bool {
        guard let year = reward.year, let quarter = reward.quarter else { return false }
        let current = period(on: date)
        return year < current.0 || (year == current.0 && quarter < current.1)
    }
    static func isDuplicate(in rewards: [Reward], excluding existing: Reward?, category: String, percentage: Decimal, conditions: String?, year: Int?, quarter: Int?) -> Bool {
        rewards.contains {
            $0 !== existing && key($0.category) == key(category) && $0.percentage == percentage &&
            trimmed($0.conditions ?? "") == trimmed(conditions ?? "") && $0.year == year && $0.quarter == quarter
        }
    }
    static func sorted(_ rewards: [Reward]) -> [Reward] {
        rewards.sorted {
            let category = $0.category.localizedCaseInsensitiveCompare($1.category)
            if category != .orderedSame { return category == .orderedAscending }
            if $0.percentage != $1.percentage { return $0.percentage > $1.percentage }
            return ($0.card?.name ?? "").localizedCaseInsensitiveCompare($1.card?.name ?? "") == .orderedAscending
        }
    }
    static func search(_ rewards: [Reward], query: String, on date: Date) -> [Reward] {
        let term = trimmed(query)
        guard !term.isEmpty else { return [] }
        return sorted(rewards.filter { isActive($0, on: date) && $0.category.localizedCaseInsensitiveContains(term) })
    }
    static func winners(_ rewards: [Reward], on date: Date) -> [Reward] {
        let active = rewards.filter { isActive($0, on: date) }
        let groups = Dictionary(grouping: active, by: { key($0.category) })
        var seen = Set<String>()
        let winners = groups.values.flatMap { group -> [Reward] in
            guard let maximum = group.map(\.percentage).max() else { return [] }
            return group.filter { $0.percentage == maximum }
        }
        return sorted(winners).filter {
            let identity = "\(String(describing: $0.card?.persistentModelID))|\(key($0.category))|\($0.percentage)|\(trimmed($0.conditions ?? ""))"
            return seen.insert(identity).inserted
        }
    }
}

enum SeedData {
    // A deterministic transcription of SAMPLE_DATA.txt. A missing quarterly rate is 5%.
    static let cards: [(String, [(String, String, String?, Int?, Int?)])] = [
        ("APPLE CARD", [("Apple store","3",nil,nil,nil),("Uber","3","When used with Apple Pay",nil,nil),("All purchases","2","When used with Apple Pay",nil,nil)]),
        ("BANK OF AMERICA VISA", [("Online shopping","3","Includes streaming services",nil,nil),("Grocery stores","2",nil,nil,nil),("Wholesale clubs","2",nil,nil,nil),("All purchases","1",nil,nil,nil)]),
        ("AARP BARCLAYS MASTERCARD", [("Travel","3","Unlimited",nil,nil),("Restaurants","2",nil,nil,nil),("All purchases","1",nil,nil,nil)]),
        ("BEST BUY CITI VISA", [("Best Buy","6",nil,nil,nil),("Gas","3",nil,nil,nil),("Restaurants","2",nil,nil,nil),("All purchases","1",nil,nil,nil),("Auto maintenance","5",nil,2026,4)]),
        ("CHASE AMAZON", [("Amazon","5",nil,nil,nil),("Chase travel","5",nil,nil,nil),("Restaurants","2",nil,nil,nil),("Gas","2",nil,nil,nil),("Local transit and rideshare","2",nil,nil,nil),("All purchases","1",nil,nil,nil)]),
        ("CHASE FREEDOM VISA", [("All purchases","1",nil,nil,nil),("Restaurants","5",nil,2026,4),("Grocery stores","5",nil,2026,4),("American Red Cross","5",nil,2026,4)]),
        ("CITI MASTERCARD", [("All purchases","1",nil,nil,nil),("Restaurants","5",nil,2026,4)]),
        ("DISCOVER", [("All purchases","1",nil,nil,nil),("Restaurants","5",nil,2026,4),("Entertainment","5",nil,2026,4),("Utilities","5",nil,2026,4)]),
        ("OnePay", [("Walmart","3",nil,nil,nil),("All purchases","1.5",nil,nil,nil)]),
        ("SAM'S CLUB MASTERCARD", [("Gas","5",nil,nil,nil),("Sam's scan & go in club","5",nil,nil,nil),("SamsClub.com","3",nil,nil,nil),("Restaurants","3",nil,nil,nil)]),
        ("Wells Fargo", [("All purchases","2",nil,nil,nil)])
    ]
    static func initialize(_ context: ModelContext, beforeSave: () throws -> Void = {}) throws {
        guard try context.fetch(FetchDescriptor<InitializationMarker>()).isEmpty else { return }
        do {
            for (name, entries) in cards {
                let card = CreditCard(name: name)
                context.insert(card)
                for (category, rate, conditions, year, quarter) in entries {
                    guard let value = Decimal(string: rate, locale: Locale(identifier: "en_US_POSIX")) else { throw CocoaError(.coderInvalidValue) }
                    context.insert(Reward(category: category, percentage: value, conditions: conditions, year: year, quarter: quarter, card: card))
                }
            }
            context.insert(InitializationMarker())
            try beforeSave()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
    static func expire(_ context: ModelContext, on date: Date) throws {
        do {
            for reward in try context.fetch(FetchDescriptor<Reward>()) where RewardLogic.isExpired(reward, on: date) { context.delete(reward) }
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
