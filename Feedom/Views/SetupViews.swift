import SwiftUI

/// Configure: pick how long.
struct ConfigureView: View {
    var mode: Mode
    var next: (DurationChoice) -> Void
    @State private var duration: DurationChoice = .halfHour

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                StepHeader(mode: mode, title: mode.label, subtitle: mode.tagline)

                GlassCard {
                    VStack(alignment: .leading, spacing: 16) {
                        SectionLabel(text: "How long?", color: mode.accent)
                        FlowLayout(spacing: 10) {
                            ForEach(DurationChoice.allCases) { choice in
                                Chip(title: choice.label, selected: duration == choice, mode: mode) {
                                    duration = choice
                                }
                            }
                        }
                        .sensoryFeedback(.selection, trigger: duration)

                        HStack(spacing: 8) {
                            Image(systemName: "timer")
                            Text(endsText)
                        }
                        .scaledFont(14, .medium)
                        .foregroundStyle(Neutral.muted)
                        .contentTransition(.opacity)
                        .animation(.easeInOut, value: duration)
                    }
                }

                Button { next(duration) } label: {
                    Text("See what will change")
                }
                .buttonStyle(.pill(.primary(mode)))
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .background(MeshBackdrop(mode: mode))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
    }

    private var endsText: String {
        let end = duration.expiry()
        return "Ends at \(end.formatted(date: .omitted, time: .shortened)), then everything goes back."
    }
}

/// Preview: exactly what will change, then Confirm.
struct PreviewView: View {
    var mode: Mode
    var duration: DurationChoice
    var cancel: () -> Void
    var confirm: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                StepHeader(mode: mode, title: "\(mode.label) \(duration.phrase)",
                           subtitle: "Here is exactly what will change.")

                GlassCard {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 8) {
                            Image(systemName: "play.rectangle.fill").foregroundStyle(Color(hex: 0xE62117))
                            SectionLabel(text: "YouTube", color: mode.accent)
                        }
                        ChangesList(mode: mode)
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "arrow.uturn.backward.circle.fill")
                                .foregroundStyle(mode.accent)
                            Text("When it ends, your settings go back to how they were.")
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .scaledFont(15, .medium)
                        .foregroundStyle(Neutral.muted)
                    }
                }

                HStack(spacing: 12) {
                    Button("Cancel", action: cancel).buttonStyle(.pill(.secondary))
                    Button("Confirm", action: confirm)
                        .buttonStyle(.pill(.primary(mode)))
                }
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .background(MeshBackdrop(mode: mode))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
    }
}

/// Guest: a private, signed-out YouTube for a friend.
struct GuestView: View {
    var cancel: () -> Void
    var open: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                StepHeader(mode: .guest, title: "Guest session", subtitle: "Here is exactly what will happen.")

                GlassCard {
                    VStack(alignment: .leading, spacing: 14) {
                        ChangesList(mode: .guest)
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "hand.wave.fill").foregroundStyle(Mode.guest.accent)
                            Text("Your friend just closes it when they're done. Nothing they watch is kept.")
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .scaledFont(15, .medium)
                        .foregroundStyle(Neutral.muted)
                    }
                }

                HStack(spacing: 12) {
                    Button("Cancel", action: cancel).buttonStyle(.pill(.secondary))
                    Button("Open", action: open).buttonStyle(.pill(.primary(.guest)))
                }
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .background(MeshBackdrop(mode: .guest))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
    }
}

struct StepHeader: View {
    var mode: Mode
    var title: String
    var subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ModeBadge(mode: mode, size: 56)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .scaledFont(32, .bold)
                    .tracking(-0.6)
                    .foregroundStyle(Neutral.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .scaledFont(17, .medium)
                    .foregroundStyle(Neutral.muted)
            }
        }
        .padding(.top, 4)
    }
}
