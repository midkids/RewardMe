import Foundation
import SwiftData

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
