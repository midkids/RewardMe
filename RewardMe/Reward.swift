import Foundation
import SwiftData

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
