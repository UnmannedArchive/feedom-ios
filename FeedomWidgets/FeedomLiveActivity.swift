import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct FeedomLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FeedomActivityAttributes.self) { context in
            LockScreenView(state: context.state, sessionID: context.attributes.sessionID, isStale: context.isStale)
                .activityBackgroundTint(context.state.mode.accent.opacity(0.92))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let state = context.state
            let mode = state.mode
            let sessionID = context.attributes.sessionID
            let ended = context.isStale || state.expiresAt <= .now
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        Image(systemName: mode.symbol)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(mode.gradient))
                        Text(mode.label)
                            .font(.system(size: 16, weight: .semibold))
                            .lineLimit(1)
                    }
                    .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    RemainingText(state: state, isStale: context.isStale)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(mode.mesh[0])
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if ended {
                        Text("YouTube is back to normal.")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.secondary)
                    } else {
                        VStack(spacing: 10) {
                            ProgressView(timerInterval: state.startedAt...max(state.startedAt, state.expiresAt),
                                         countsDown: true) {
                                EmptyView()
                            } currentValueLabel: { EmptyView() }
                            .tint(mode.mesh[0])
                            ActionButtons(sessionID: sessionID)
                        }
                        .padding(.horizontal, 4)
                    }
                }
            } compactLeading: {
                Image(systemName: mode.symbol)
                    .foregroundStyle(mode.mesh[0])
            } compactTrailing: {
                RemainingText(state: state, isStale: context.isStale)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(mode.mesh[0])
                    .frame(maxWidth: 52)
            } minimal: {
                Image(systemName: mode.symbol)
                    .foregroundStyle(mode.mesh[0])
            }
            .keylineTint(mode.accent)
        }
    }
}

private struct RemainingText: View {
    var state: FeedomActivityAttributes.ContentState
    var isStale: Bool

    var body: some View {
        let now = Date.now
        if isStale || state.expiresAt <= now {
            Text("Done")
        } else {
            Text(timerInterval: now...state.expiresAt, countsDown: true)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        }
    }
}

private struct LockScreenView: View {
    var state: FeedomActivityAttributes.ContentState
    var sessionID: String
    var isStale: Bool

    var body: some View {
        let mode = state.mode
        let now = Date.now
        let ended = isStale || state.expiresAt <= now
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: mode.symbol)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.white.opacity(0.2)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(ended ? "\(mode.label) has ended" : "\(mode.label) is on")
                        .font(.system(size: 17, weight: .bold))
                    Text(ended ? "YouTube is back to normal." : mode.tagline)
                        .font(.system(size: 13, weight: .medium))
                        .opacity(0.85)
                }
                Spacer()
                if !ended {
                    Text(timerInterval: now...state.expiresAt, countsDown: true)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 110, alignment: .trailing)
                }
            }
            if !ended {
                ProgressView(timerInterval: state.startedAt...max(state.startedAt, state.expiresAt), countsDown: true) {
                    EmptyView()
                } currentValueLabel: { EmptyView() }
                .tint(.white)
                ActionButtons(sessionID: sessionID)
            }
        }
        .foregroundStyle(.white)
        .padding(16)
    }
}

private struct ActionButtons: View {
    var sessionID: String

    var body: some View {
        HStack(spacing: 10) {
            Button(intent: AddTimeIntent(sessionID: sessionID)) {
                Label("15 min", systemImage: "plus")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(maxWidth: .infinity)
            }
            .tint(.white.opacity(0.25))
            Button(intent: EndModeIntent(sessionID: sessionID)) {
                Text("End now")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(maxWidth: .infinity)
            }
            .tint(Color(hex: 0xB42318))
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .foregroundStyle(.white)
    }
}
