import SwiftUI

/// First launch: what Feedom is, the four modes, and privacy + notifications.
struct OnboardingView: View {
    @Environment(FeedomStore.self) private var store
    var done: () -> Void
    @State private var page: Int = {
        #if DEBUG
        return UserDefaults.standard.integer(forKey: "feedomOnboardPage")
        #else
        return 0
        #endif
    }()

    var body: some View {
        ZStack {
            MeshBackdrop(mode: [nil, Mode.relax, Mode.accessibility][page])
            VStack(spacing: 0) {
                TabView(selection: $page) {
                    welcome.tag(0)
                    modes.tag(1)
                    privacy.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: page)

                PageDots(count: 3, index: page)
                    .padding(.bottom, 18)

                Button {
                    if page < 2 {
                        withAnimation { page += 1 }
                    } else {
                        Task {
                            await store.requestNotificationPermission()
                            done()
                        }
                    }
                } label: {
                    Text(page < 2 ? "Continue" : "Get started")
                }
                .buttonStyle(.pill(.primary(page == 0 ? nil : [Mode.relax, .relax, .accessibility][page])))
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
                .sensoryFeedback(.selection, trigger: page)
            }
        }
        #if DEBUG
        .task {
            guard UserDefaults.standard.bool(forKey: "feedomDemo") else { return }
            for _ in 0..<2 {
                try? await Task.sleep(for: .seconds(3.2))
                withAnimation { page += 1 }
            }
            try? await Task.sleep(for: .seconds(3.2))
            done()
        }
        #endif
    }

    private var welcome: some View {
        OnboardingPage {
            FeedomMark(size: 96)
                .padding(.bottom, 8)
            Text("YouTube, on your terms")
                .scaledFont(34, .bold)
                .tracking(-0.8)
                .multilineTextAlignment(.center)
            Text("Feedom changes how YouTube treats you with one tap. Pick a mode, see exactly what it changes, and it turns itself off when the timer ends.")
                .scaledFont(17, .medium)
                .foregroundStyle(Neutral.muted)
                .multilineTextAlignment(.center)
        }
    }

    private var modes: some View {
        OnboardingPage {
            Text("Modes, not settings")
                .scaledFont(30, .bold)
                .tracking(-0.6)
                .multilineTextAlignment(.center)
            VStack(spacing: 10) {
                ForEach(Mode.allCases) { mode in
                    HStack(spacing: 14) {
                        ModeBadge(mode: mode, size: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(mode.label).scaledFont(17, .bold)
                            Text(mode.tagline).scaledFont(15, .medium).foregroundStyle(Neutral.muted)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.white.opacity(0.7)))
                }
            }
        }
    }

    private var privacy: some View {
        OnboardingPage {
            Image(systemName: "lock.shield.fill")
                .scaledFont(64, .semibold)
                .foregroundStyle(Mode.accessibility.gradient)
                .padding(.bottom, 4)
            Text("Everything stays on this iPhone")
                .scaledFont(30, .bold)
                .tracking(-0.6)
                .multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 14) {
                PrivacyRow(symbol: "person.crop.circle.badge.xmark", text: "No Feedom account, no tracking, no analytics.")
                PrivacyRow(symbol: "arrow.uturn.backward.circle", text: "When a mode ends, YouTube goes back to how it was.")
                PrivacyRow(symbol: "bell.badge", text: "Allow notifications to get a heads-up when a mode ends.")
            }
            .padding(18)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.white.opacity(0.7)))
        }
    }
}

private struct OnboardingPage<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(spacing: 18) { content }
                .foregroundStyle(Neutral.ink)
                .padding(.horizontal, 28)
                .padding(.vertical, 40)
                .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .defaultScrollAnchor(.center)
    }
}

private struct PrivacyRow: View {
    var symbol: String
    var text: String
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .scaledFont(18, .semibold)
                .foregroundStyle(Mode.accessibility.accent)
                .frame(width: 26)
            Text(text)
                .scaledFont(16, .medium)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct PageDots: View {
    var count: Int
    var index: Int
    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i == index ? Neutral.ink : Neutral.ink.opacity(0.2))
                    .frame(width: i == index ? 22 : 8, height: 8)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: index)
        .accessibilityElement()
        .accessibilityLabel("Page \(index + 1) of \(count)")
    }
}
