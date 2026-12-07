import AppIntents

/// Used in a Shortcuts automation ("When YouTube is opened"). If a mode is on, Feedom comes
/// forward and opens YouTube inside Feedom, where the mode works. Otherwise it does nothing,
/// so the YouTube app opens as usual.
struct BackToFeedomIntent: AppIntent {
    static var title: LocalizedStringResource = "Back to Feedom during a mode"
    static var description = IntentDescription(
        "If a Feedom mode is on, opens YouTube in Feedom so the mode keeps working. Does nothing when no mode is on."
    )

    @available(iOS 26.0, *)
    static var supportedModes: IntentModes { [.background, .foreground(.dynamic)] }

    @MainActor
    func perform() async throws -> some IntentResult {
        if #available(iOS 26.0, *), FeedomStore.shared.redirectFromYouTubeApp() {
            try await continueInForeground(nil, alwaysConfirm: false)
        }
        return .result()
    }
}

struct FeedomShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: BackToFeedomIntent(),
                    phrases: ["Back to \(.applicationName)"],
                    shortTitle: "Back to Feedom",
                    systemImageName: "arrow.uturn.backward.circle.fill")
    }
}
