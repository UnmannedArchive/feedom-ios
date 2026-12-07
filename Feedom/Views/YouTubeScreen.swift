import SwiftUI

/// YouTube inside Feedom, with the running mode applied and shown in the top bar.
struct YouTubeScreen: View {
    @Environment(FeedomStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let browser: Browser
    private var isGuest: Bool { browser.isGuest }

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()
            content(browser)
        }
        .onAppear { browser.apply(isGuest ? nil : store.active) }
        // Don't keep playing in the background once you're back in Feedom.
        .onDisappear { browser.pauseMedia() }
    }

    private func content(_ browser: Browser) -> some View {
        @Bindable var browser = browser
        return VStack(spacing: 0) {
            topBar(browser)
            ZStack(alignment: .top) {
                WebViewContainer(webView: browser.webView)
                    .ignoresSafeArea(edges: .bottom)
                if let message = browser.loadError {
                    LoadErrorView(message: message, retry: browser.retry)
                        .transition(.opacity)
                }
                if browser.isLoading && browser.progress < 1 {
                    GeometryReader { geo in
                        Capsule()
                            .fill(accentGradient)
                            .frame(width: max(24, geo.size.width * browser.progress), height: 3)
                            .animation(.easeOut(duration: 0.25), value: browser.progress)
                    }
                    .frame(height: 3)
                    .transition(.opacity)
                }
            }
        }
        .toastHost($browser.toast)
    }

    private var accentGradient: LinearGradient {
        if isGuest { return Mode.guest.gradient }
        if let mode = store.active?.mode { return mode.gradient }
        return LinearGradient(colors: [Neutral.accent, Neutral.accent2], startPoint: .leading, endPoint: .trailing)
    }

    private func topBar(_ browser: Browser) -> some View {
        HStack(spacing: 10) {
            Button {
                dismiss()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left").scaledFont(15, .bold)
                    FeedomMark(size: 26)
                }
                .padding(.leading, 4)
                .frame(height: 40)
                .contentShape(Rectangle())
            }
            .accessibilityLabel(isGuest ? "End guest session" : "Back to Feedom")

            Spacer(minLength: 4)
            statusPill
            Spacer(minLength: 4)

            HStack(spacing: 4) {
                barButton("chevron.backward", enabled: browser.canGoBack, label: "Back") { browser.goBack() }
                barButton("house.fill", enabled: true, label: "YouTube home") { browser.goHome() }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .foregroundStyle(Color.primary)
        .background(.bar)
        .overlay(alignment: .bottom) { Divider() }
    }

    private func barButton(_ symbol: String, enabled: Bool, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .scaledFont(16, .semibold)
                .frame(width: 38, height: 38)
                .contentShape(Rectangle())
        }
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.3)
        .accessibilityLabel(label)
    }

    @ViewBuilder private var statusPill: some View {
        if isGuest {
            pill(symbol: "person.badge.plus", text: "Guest · Private", gradient: Mode.guest.gradient)
        } else if let session = store.active {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let left = session.remaining(at: context.date)
                pill(symbol: session.mode.symbol,
                     text: "\(session.mode.label) · \(CountdownRing.clock(left))",
                     gradient: session.mode.gradient)
            }
            .onTapGesture { dismiss() }
            .transition(.scale.combined(with: .opacity))
        } else {
            Text("No mode on")
                .scaledFont(14, .semibold)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .frame(minHeight: 32)
                .background(Capsule().fill(Color.secondary.opacity(0.12)))
                .onTapGesture { dismiss() }
        }
    }

    private func pill(symbol: String, text: String, gradient: LinearGradient) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol).scaledFont(13, .bold)
            Text(text)
                .scaledFont(14, .bold)
                .monospacedDigit()
                .lineLimit(1)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .frame(minHeight: 32)
        .background(Capsule().fill(gradient))
        .shadow(color: .black.opacity(0.12), radius: 6, y: 3)
    }
}

private struct LoadErrorView: View {
    var message: String
    var retry: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "wifi.exclamationmark")
                .scaledFont(44, .semibold)
                .foregroundStyle(Neutral.accent)
            Text("Can't reach YouTube")
                .scaledFont(22, .bold)
                .foregroundStyle(Neutral.ink)
            Text(message)
                .scaledFont(16, .medium)
                .foregroundStyle(Neutral.muted)
                .multilineTextAlignment(.center)
            Button("Try again", action: retry)
                .buttonStyle(.pill(.primary(nil)))
                .frame(maxWidth: 240)
                .padding(.top, 6)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(MeshBackdrop(mode: nil))
    }
}
