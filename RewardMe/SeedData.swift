import Foundation
import SwiftData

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
