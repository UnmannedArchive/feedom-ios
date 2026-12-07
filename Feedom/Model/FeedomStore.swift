import ActivityKit
import SwiftUI
import UIKit
import UserNotifications
import os

private let log = Logger(subsystem: "app.feedom", category: "store")

struct ActiveSession: Codable, Equatable {
    var mode: Mode
    var duration: DurationChoice
    var startedAt: Date
    var expiresAt: Date
    var id: String

    var total: TimeInterval { max(1, expiresAt.timeIntervalSince(startedAt)) }
    func remaining(at date: Date = .now) -> TimeInterval { max(0, expiresAt.timeIntervalSince(date)) }
}

struct Toast: Identifiable, Equatable {
    let id = UUID()
    var text: String
    var symbol: String
    var mode: Mode?
}

/// Holds the running mode, its timer, the "ended" notification and the Live Activity.
/// Everything stays on the phone.
@MainActor
@Observable
final class FeedomStore {
    static let shared = FeedomStore()

    private(set) var active: ActiveSession?
    var toast: Toast?
    /// Set by a Home Screen quick action; RootView opens that mode's preview.
    var pendingQuickAction: Mode?
    /// Set when the "Back to Feedom" automation brings you here from the YouTube app; RootView opens YouTube in Feedom.
    var pendingOpenYouTube = false

    private static let key = "feedom.active.v1"
    private static let youTubeAppKey = "feedom.youtubeApp.allowedSession"
    private static let notificationID = "feedom.mode.ended"
    @ObservationIgnored private var ticker: Timer?

    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let saved = try? JSONDecoder().decode(ActiveSession.self, from: data) {
            active = saved
        }
        applyLaunchArguments()
        checkExpiry()
        Task { await syncLiveActivity() }
        ticker = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkExpiry() }
        }
        updateQuickActions()
    }

    // MARK: - Actions

    func start(_ mode: Mode, for duration: DurationChoice) {
        let now = Date()
        let session = ActiveSession(mode: mode, duration: duration, startedAt: now,
                                    expiresAt: duration.expiry(from: now), id: UUID().uuidString)
        active = session
        save()
        scheduleEndNotification(for: session)
        Task { await syncLiveActivity() }
    }

    /// Adds time to the running mode. Does nothing if it has already ended (or, from the Lock Screen,
    /// if the button belongs to an older session).
    @discardableResult
    func extend(by seconds: TimeInterval, sessionID: String? = nil) -> Bool {
        checkExpiry()
        guard var session = active, sessionID == nil || sessionID == session.id else { return false }
        session.expiresAt = session.expiresAt.addingTimeInterval(seconds)
        active = session
        save()
        scheduleEndNotification(for: session)
        Task { await syncLiveActivity() }
        toast = Toast(text: "\(session.mode.label) now ends at \(session.expiresAt.formatted(date: .omitted, time: .shortened)).",
                      symbol: "plus.circle.fill", mode: session.mode)
        return true
    }

    func endNow(sessionID: String? = nil) {
        guard let session = active, sessionID == nil || sessionID == session.id else { return }
        finish()
        toast = Toast(text: "\(session.mode.label) is off. YouTube is back to how it was.",
                      symbol: "arrow.uturn.backward.circle.fill", mode: nil)
    }

    /// Lock Screen buttons: change the store, then wait until the Live Activity has caught up,
    /// so iOS doesn't suspend Feedom halfway through.
    func endFromLockScreen(sessionID: String) async {
        endNow(sessionID: sessionID)
        await syncLiveActivity()
    }

    func extendFromLockScreen(sessionID: String) async {
        if extend(by: 15 * 60, sessionID: sessionID) {
            await syncLiveActivity()
        }
    }

    // MARK: - YouTube app

    /// You chose "Open the YouTube app anyway": don't send you back for the rest of this mode.
    func allowYouTubeAppForCurrentSession() {
        UserDefaults.standard.set(active?.id, forKey: Self.youTubeAppKey)
    }

    /// Called by the "Back to Feedom" automation when the YouTube app opens.
    /// Returns true if Feedom should come forward (a mode is on and you didn't choose the YouTube app).
    func redirectFromYouTubeApp() -> Bool {
        checkExpiry()
        guard let session = active,
              UserDefaults.standard.string(forKey: Self.youTubeAppKey) != session.id else { return false }
        pendingOpenYouTube = true
        toast = Toast(text: "\(session.mode.label) is on, so YouTube opens in Feedom.",
                      symbol: session.mode.symbol, mode: session.mode)
        return true
    }

    func checkExpiry() {
        guard let session = active, Date() >= session.expiresAt else { return }
        finish()
        toast = Toast(text: "\(session.mode.label) has ended. YouTube is back to normal.",
                      symbol: "checkmark.circle.fill", mode: nil)
    }

    private func finish() {
        active = nil
        save()
        notificationGeneration += 1
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.notificationID])
        Task { await syncLiveActivity() }
    }

    private func save() {
        if let active, let data = try? JSONEncoder().encode(active) {
            UserDefaults.standard.set(data, forKey: Self.key)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.key)
        }
    }

    // MARK: - Notification

    @ObservationIgnored private var notificationGeneration = 0

    func requestNotificationPermission() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    private func scheduleEndNotification(for session: ActiveSession) {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "feedomDemo") { return } // no permission popup in demo recordings
        #endif
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [Self.notificationID])
        notificationGeneration += 1
        let generation = notificationGeneration
        Task {
            let settings = await center.notificationSettings()
            var allowed = settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
            if settings.authorizationStatus == .notDetermined {
                allowed = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            }
            // Only schedule if nothing changed while we waited (ended, extended or replaced).
            guard allowed, generation == notificationGeneration, active == session else { return }
            let content = UNMutableNotificationContent()
            content.title = "\(session.mode.label) has ended"
            content.body = "YouTube is back to normal."
            content.sound = .default
            let seconds = max(1, session.expiresAt.timeIntervalSinceNow)
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: Self.notificationID, content: content, trigger: trigger))
        }
    }

    // MARK: - Live Activity (Lock Screen + Dynamic Island)

    private func syncLiveActivity() async {
        let current = Activity<FeedomActivityAttributes>.activities
        guard let session = active else {
            for activity in current { await activity.end(nil, dismissalPolicy: .immediate) }
            return
        }
        let state = FeedomActivityAttributes.ContentState(mode: session.mode, startedAt: session.startedAt,
                                                          expiresAt: session.expiresAt)
        let content = ActivityContent(state: state, staleDate: session.expiresAt)
        var updated = false
        for activity in current {
            if activity.attributes.sessionID == session.id {
                updated = true
                await activity.update(content)
            } else {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
        // The session may have changed while we were awaiting.
        guard !updated, active == session else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            log.notice("Live Activities are turned off for Feedom")
            return
        }
        do {
            let activity = try Activity.request(attributes: FeedomActivityAttributes(sessionID: session.id),
                                                content: content, pushType: nil)
            log.notice("Live Activity started \(activity.id, privacy: .public)")
        } catch {
            log.error("Live Activity failed: \(String(describing: error), privacy: .public)")
        }
    }

    // MARK: - Home Screen quick actions

    private func updateQuickActions() {
        UIApplication.shared.shortcutItems = [Mode.relax, .discover, .accessibility].map { mode in
            UIApplicationShortcutItem(type: "feedom.\(mode.rawValue)", localizedTitle: mode.label,
                                      localizedSubtitle: mode.tagline,
                                      icon: UIApplicationShortcutIcon(systemImageName: mode.symbol))
        }
    }

    func handle(shortcut: UIApplicationShortcutItem) {
        let raw = shortcut.type.replacingOccurrences(of: "feedom.", with: "")
        if let mode = Mode(rawValue: raw) { pendingQuickAction = mode }
    }

    // MARK: - Debug

    /// Debug-only launch arguments for screenshots: -feedomMode relax [-feedomMinutes 25]
    private func applyLaunchArguments() {
        #if DEBUG
        let defaults = UserDefaults.standard
        if let raw = defaults.string(forKey: "feedomMode") {
            if raw == "none" { active = nil; save(); return }
            if let mode = Mode(rawValue: raw) {
                let minutes = defaults.double(forKey: "feedomMinutes")
                let now = Date()
                let left = minutes > 0 ? minutes : 24.5
                active = ActiveSession(mode: mode, duration: .halfHour, startedAt: now.addingTimeInterval(-(30 - left) * 60),
                                       expiresAt: now.addingTimeInterval(left * 60), id: "debug-\(raw)")
            }
        }
        if defaults.bool(forKey: "feedomResetOnboarding") { defaults.removeObject(forKey: "feedom.onboarded") }
        #endif
    }
}
