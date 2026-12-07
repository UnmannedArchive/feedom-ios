import SwiftUI

struct HomeView: View {
    @Environment(FeedomStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    var pick: (Mode) -> Void
    var openYouTube: () -> Void
    var openAbout: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                if let session = store.active {
                    ActiveCard(session: session, openYouTube: openYouTube,
                               addTime: { store.extend(by: 15 * 60) },
                               endNow: {
                                   withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { store.endNow() }
                               })
                    .transition(.asymmetric(insertion: .scale(scale: 0.94).combined(with: .opacity),
                                            removal: .opacity))
                } else {
                    idleCard
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                }
                Label("Everything stays on this iPhone.", systemImage: "lock.fill")
                    .scaledFont(13, .medium)
                    .foregroundStyle(Neutral.muted)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 32)
            .animation(.spring(response: 0.5, dampingFraction: 0.85), value: store.active?.id)
        }
        .scrollIndicators(.hidden)
        .background(MeshBackdrop(mode: store.active?.mode))
        .toolbar(.hidden, for: .navigationBar)
    }

    private var header: some View {
        HStack(spacing: 12) {
            FeedomMark(size: 42)
            VStack(alignment: .leading, spacing: 0) {
                Text("Feedom")
                    .scaledFont(32, .bold)
                    .tracking(-0.6)
                    .foregroundStyle(Neutral.ink)
                Text("Modes, not settings")
                    .scaledFont(14, .medium)
                    .foregroundStyle(Neutral.muted)
            }
            Spacer()
            Button(action: openAbout) {
                Image(systemName: "info.circle")
                    .scaledFont(20, .semibold)
                    .foregroundStyle(Neutral.ink.opacity(0.7))
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(.white.opacity(0.6)))
            }
            .accessibilityLabel("About Feedom")
        }
        .padding(.top, 12)
    }

    private var idleCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 18) {
                Text("Pick a mode. You'll see what it changes before it starts.")
                    .scaledFont(17, .medium)
                    .foregroundStyle(Neutral.muted)
                    .fixedSize(horizontal: false, vertical: true)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12),
                                         count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 12) {
                    ForEach(Mode.allCases) { mode in
                        ModeTile(mode: mode) { pick(mode) }
                    }
                }

                VStack(spacing: 4) {
                    Button(action: openYouTube) {
                        Label("Open YouTube", systemImage: "play.rectangle.fill")
                    }
                    .buttonStyle(.pill(.secondary))

                    YouTubeAppLink(mode: nil, watchInFeedom: openYouTube)
                }
            }
        }
    }
}

struct ModeTile: View {
    var mode: Mode
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: mode.symbol)
                    .scaledFont(17, .semibold)
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.white.opacity(0.22)))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.white.opacity(0.45), lineWidth: 1))
                Spacer(minLength: 14)
                Text(mode.label)
                    .scaledFont(17, .bold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(mode.tagline)
                    .scaledFont(13, .medium)
                    .opacity(0.92)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 3)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 148, alignment: .topLeading)
            .padding(14)
            .background {
                ZStack(alignment: .topTrailing) {
                    mode.gradient
                    Circle().fill(.white.opacity(0.16)).frame(width: 96, height: 96).offset(x: 30, y: -34)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.3), lineWidth: 1))
            .shadow(color: mode.accent.opacity(0.35), radius: 12, y: 8)
        }
        .buttonStyle(TileButtonStyle())
        .accessibilityLabel("\(mode.label). \(mode.tagline)")
    }
}

struct TileButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.65), value: configuration.isPressed)
            .sensoryFeedback(.selection, trigger: configuration.isPressed) { _, pressed in pressed }
    }
}
