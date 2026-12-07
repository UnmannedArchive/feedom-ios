import SwiftUI

enum Route: Hashable {
    case configure(Mode)
    case preview(Mode, DurationChoice)
    case guest
}

struct RootView: View {
    @Environment(FeedomStore.self) private var store
    @State private var path: [Route] = []
    @State private var showYouTube = false
    @State private var showGuest = false
    @State private var showAbout = false
    @State private var showRedirectSetup = false
    /// One YouTube browser for the whole app, so a mode can be undone even while YouTube isn't on screen,
    /// and so you keep your place when you come back.
    @State private var mainBrowser: Browser?
    /// Guest browsers are private and thrown away when the guest session closes.
    @State private var guestBrowser: Browser?
    @AppStorage("feedom.onboarded") private var onboarded = false

    var body: some View {
        @Bindable var store = store
        NavigationStack(path: $path) {
            HomeView(
                pick: { mode in path.append(mode == .guest ? .guest : .configure(mode)) },
                openYouTube: openYouTube,
                openAbout: { showAbout = true }
            )
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .configure(let mode):
                    ConfigureView(mode: mode) { duration in path.append(.preview(mode, duration)) }
                case .preview(let mode, let duration):
                    PreviewView(mode: mode, duration: duration,
                                cancel: { path.removeAll() },
                                confirm: {
                                    store.start(mode, for: duration)
                                    path.removeAll()
                                    Task { @MainActor in
                                        try? await Task.sleep(for: .milliseconds(450))
                                        openYouTube()
                                    }
                                })
                case .guest:
                    GuestView(cancel: { path.removeAll() },
                              open: {
                                  path.removeAll()
                                  openGuest()
                              })
                }
            }
        }
        .tint(Neutral.ink)
        .toastHost($store.toast)
        .fullScreenCover(isPresented: $showYouTube) {
            if let mainBrowser {
                YouTubeScreen(browser: mainBrowser).environment(store)
            }
        }
        .fullScreenCover(isPresented: $showGuest, onDismiss: { guestBrowser = nil }) {
            if let guestBrowser {
                YouTubeScreen(browser: guestBrowser).environment(store)
            }
        }
        .onChange(of: store.active) { _, session in
            // Runs even when YouTube is closed, so End now / timer end put YouTube's settings back right away.
            mainBrowser?.apply(session)
        }
        .sheet(isPresented: $showRedirectSetup) {
            NavigationStack { RedirectSetupView() }
        }
        .sheet(isPresented: $showAbout) {
            AboutView(replayIntro: { onboarded = false })
        }
        .fullScreenCover(isPresented: Binding(get: { !onboarded }, set: { onboarded = !$0 })) {
            OnboardingView { withAnimation { onboarded = true } }
                .environment(store)
        }
        .onAppear(perform: applyLaunchScreen)
        .onChange(of: store.pendingOpenYouTube, initial: true) { _, open in
            guard open else { return }
            store.pendingOpenYouTube = false
            showGuest = false
            showAbout = false
            path = []
            openYouTube()
        }
        .onChange(of: store.pendingQuickAction, initial: true) { _, mode in
            guard let mode else { return }
            store.pendingQuickAction = nil
            showYouTube = false
            showGuest = false
            showAbout = false
            if store.active == nil {
                path = [.configure(mode), .preview(mode, .halfHour)]
            } else {
                path = []
            }
        }
    }

    private func openYouTube() {
        if mainBrowser == nil { mainBrowser = Browser(isGuest: false, session: store.active) }
        showYouTube = true
    }

    private func openGuest() {
        guestBrowser = Browser(isGuest: true, session: nil)
        showGuest = true
    }

    /// Debug-only: -feedomScreen configure|preview|guest|youtube|guestYouTube [-feedomPick discover]
    private func applyLaunchScreen() {
        #if DEBUG
        let defaults = UserDefaults.standard
        let pick = Mode(rawValue: defaults.string(forKey: "feedomPick") ?? "") ?? .relax
        if defaults.string(forKey: "feedomScreen") != nil || defaults.string(forKey: "feedomMode") != nil,
           !defaults.bool(forKey: "feedomResetOnboarding") {
            onboarded = true
        }
        switch defaults.string(forKey: "feedomScreen") {
        case "configure": path = [.configure(pick)]
        case "preview": path = [.configure(pick), .preview(pick, .halfHour)]
        case "guest": path = [.guest]
        case "youtube": openYouTube()
        case "guestYouTube": openGuest()
        case "about": showAbout = true
        case "redirect": _ = store.redirectFromYouTubeApp()
        case "redirectSetup": showRedirectSetup = true
        default: break
        }
        // -feedomEndAfter 20 [-feedomCloseFirst YES]: test that ending a mode puts YouTube back,
        // including when YouTube has been closed first.
        let endAfter = defaults.double(forKey: "feedomEndAfter")
        if endAfter > 0 {
            let closeFirst = defaults.bool(forKey: "feedomCloseFirst")
            Task { @MainActor in
                if closeFirst {
                    try? await Task.sleep(for: .seconds(endAfter - 3))
                    showYouTube = false
                    try? await Task.sleep(for: .seconds(3))
                } else {
                    try? await Task.sleep(for: .seconds(endAfter))
                }
                store.endNow()
            }
        }
        #endif
    }
}
