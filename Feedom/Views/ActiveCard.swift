import SwiftUI

/// The "Relax is on" card: countdown ring, what changed, Watch YouTube, End now.
struct ActiveCard: View {
    var session: ActiveSession
    var openYouTube: () -> Void
    var addTime: () -> Void
    var endNow: () -> Void

    var body: some View {
        let mode = session.mode
        GlassCard {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 12) {
                    ModeBadge(mode: mode, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(mode.label) is on")
                            .scaledFont(24, .bold)
                            .tracking(-0.4)
                            .foregroundStyle(Neutral.ink)
                        Text(mode.tagline)
                            .scaledFont(15, .medium)
                            .foregroundStyle(Neutral.muted)
                    }
                }

                CountdownRing(session: session)
                    .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: 10) {
                    SectionLabel(text: "What changed", color: mode.accent)
                    ChangesList(mode: mode)
                }

                VStack(spacing: 12) {
                    Button(action: openYouTube) {
                        Label("Watch YouTube", systemImage: "play.fill")
                    }
                    .buttonStyle(.pill(.primary(mode)))

                    YouTubeAppLink(mode: mode, watchInFeedom: openYouTube)

                    HStack(spacing: 12) {
                        Button(action: addTime) {
                            Label("15 min", systemImage: "plus")
                        }
                        .buttonStyle(.pill(.secondary))
                        .accessibilityLabel("Add 15 minutes")
                        .sensoryFeedback(.increase, trigger: session.expiresAt)

                        Button(action: endNow) {
                            Text("End now")
                        }
                        .buttonStyle(.pill(.danger))
                    }
                }

                Text("It turns itself off at \(session.expiresAt.formatted(date: .omitted, time: .shortened)).")
                    .scaledFont(13, .medium)
                    .foregroundStyle(Neutral.muted)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

struct CountdownRing: View {
    var session: ActiveSession

    /// True only while the session still ends at the midnight it was started for (not after +15 min).
    private var untilMidnight: Bool {
        session.duration == .midnight && session.expiresAt == DurationChoice.midnight.expiry(from: session.startedAt)
    }

    var body: some View {
        let mode = session.mode
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = session.remaining(at: context.date)
            let progress = remaining / session.total
            ZStack {
                Circle()
                    .stroke(mode.accent.opacity(0.12), lineWidth: 14)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(AngularGradient(colors: [mode.accent2, mode.accent, mode.accent2], center: .center),
                            style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: mode.accent.opacity(0.35), radius: 8)
                    .animation(.linear(duration: 1), value: progress)
                VStack(spacing: 2) {
                    Text(Self.clock(remaining))
                        .scaledFont(46, .bold, design: .rounded)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .tracking(-1)
                        .foregroundStyle(mode.gradient)
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.snappy, value: Int(remaining))
                    Text(untilMidnight ? "left until midnight" : "left")
                        .scaledFont(14, .semibold)
                        .foregroundStyle(Neutral.muted)
                }
            }
            .padding(18)
            .frame(width: 210, height: 210)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(Int((remaining / 60).rounded(.up))) minutes left")
        }
    }

    static func clock(_ seconds: TimeInterval) -> String {
        let s = Int(seconds.rounded(.up))
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%d:%02d", m, sec)
    }
}
