import AppIntents
import Foundation

// Compiled into both the app and the widget extension. Live Activity intents run inside
// the app's process, so only the app build calls into FeedomStore. Each button carries the
// session it was made for, so a late tap can't end or extend a newer mode.

/// "End now" on the Lock Screen / Dynamic Island.
struct EndModeIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "End Feedom mode"
    static var description = IntentDescription("Turns the running mode off and puts YouTube back to normal.")

    @Parameter(title: "Session") var sessionID: String

    init() {}
    init(sessionID: String) { self.sessionID = sessionID }

    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        await FeedomStore.shared.endFromLockScreen(sessionID: sessionID)
        #endif
        return .result()
    }
}

/// "+15 min" on the Lock Screen / Dynamic Island.
struct AddTimeIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Add 15 minutes"
    static var description = IntentDescription("Keeps the running mode on for 15 more minutes.")

    @Parameter(title: "Session") var sessionID: String

    init() {}
    init(sessionID: String) { self.sessionID = sessionID }

    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        await FeedomStore.shared.extendFromLockScreen(sessionID: sessionID)
        #endif
        return .result()
    }
}
