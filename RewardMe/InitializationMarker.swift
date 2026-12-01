import Foundation
import SwiftData

@Model
final class InitializationMarker {
    var key: String
    init() { key = "initial-seed-v1" }
}
