import Foundation
import SwiftData

@Model
final class CreditCard {
    var name: String
    @Relationship(deleteRule: .cascade, inverse: \Reward.card) var rewards: [Reward] = []
    init(name: String) { self.name = name }
}
