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
        // Item-based, so the cover always has its browser (a Bool + optional could show a blank screen).
        .fullScreenCover(item: $guestBrowser) { browser in
            YouTubeScreen(browser: browser).environment(store)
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
            guestBrowser = nil
            showAbout = false
            path = []
            openYouTube()
        }
        .onChange(of: store.pendingQuickAction, initial: true) { _, mode in
            guard let mode else { return }
            store.pendingQuickAction = nil
            showYouTube = false
            guestBrowser = nil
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
        if defaults.bool(forKey: "feedomDemo") {
            onboarded = false
            Task { @MainActor in await runDemo() }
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

    #if DEBUG
    /// -feedomDemo YES: walks through every screen on its own, for a screen recording.
    private func runDemo() async {
        func wait(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }
        let video = URL(string: "https://m.youtube.com/watch?v=Ks-_Mh1QhMc")!
        await wait(1)
        while !onboarded { await wait(0.3) }
        await wait(2.5)

        for mode in [Mode.relax, .discover, .accessibility] {
            path = [.configure(mode)]
            await wait(2.6)
            path.append(.preview(mode, .halfHour))
            await wait(3.4)
            store.start(mode, for: .halfHour)
            path.removeAll()
            await wait(0.45)
            if mainBrowser == nil { mainBrowser = Browser(isGuest: false, session: store.active) }
            if mode == .discover { mainBrowser?.goHome() }
            if mode == .accessibility { mainBrowser?.webView.load(URLRequest(url: video)) }
            showYouTube = true
            await wait(mode == .relax ? 5.5 : 7)
            if mode == .relax {
                mainBrowser?.webView.load(URLRequest(url: video))
                await wait(6.5)
            }
            showYouTube = false
            await wait(3.4)
            store.endNow()
            await wait(2.6)
            if mode == .relax { mainBrowser?.goHome() }
        }

        path = [.guest]
        await wait(3)
        path.removeAll()
        openGuest()
        await wait(8)
        guestBrowser = nil
        await wait(1.5)

        showAbout = true
        await wait(3.5)
        showAbout = false
        await wait(0.8)
        showRedirectSetup = true
        await wait(5)
        showRedirectSetup = false
    }
    #endif
}
