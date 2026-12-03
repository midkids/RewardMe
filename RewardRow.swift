import SwiftUI
import SwiftData

struct RewardRow: View {
    let reward: Reward
    let showCard: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(reward.category).font(.headline)
            if showCard { Text(reward.card?.name ?? "") }
            Text("\(reward.percentage.formatted())%")
            if let conditions = reward.conditions, !conditions.isEmpty { Text(conditions).font(.subheadline) }
            if !showCard, let year = reward.year, let quarter = reward.quarter { Text("\(String(year)) Q\(quarter)").font(.caption) }
        }.foregroundStyle(.primary)
    }
}
