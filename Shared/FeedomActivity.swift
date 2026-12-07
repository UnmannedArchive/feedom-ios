import ActivityKit
import Foundation

/// Live Activity for a running mode: Lock Screen + Dynamic Island countdown.
struct FeedomActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var mode: Mode
        var startedAt: Date
        var expiresAt: Date
    }

    var sessionID: String
}
