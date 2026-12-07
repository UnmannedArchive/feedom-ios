import SwiftUI
import WebKit

/// One WKWebView showing mobile YouTube, with Feedom's page script installed.
/// Guest browsers use a non-persistent data store: signed out, nothing kept.
@MainActor
@Observable
final class Browser: NSObject, Identifiable {
    let webView: WKWebView
    let isGuest: Bool
    var canGoBack = false
    var isLoading = true
    var progress: Double = 0
    var toast: Toast?
    /// Shown as a friendly card when YouTube can't load (offline, timeout).
    var loadError: String?

    @ObservationIgnored private var observations: [NSKeyValueObservation] = []
    @ObservationIgnored private var appliedKey = ""
    @ObservationIgnored private var failedURL: URL?

    static let home = URL(string: "https://m.youtube.com/")!

    init(isGuest: Bool, session: ActiveSession?) {
        self.isGuest = isGuest
        let config = WKWebViewConfiguration()
        config.websiteDataStore = isGuest ? .nonPersistent() : .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        // Present as mobile Safari so YouTube serves its normal mobile site.
        config.applicationNameForUserAgent = "Version/18.0 Mobile/15E148 Safari/604.1"
        webView = WKWebView(frame: .zero, configuration: config)
        super.init()

        config.userContentController.add(WeakMessageHandler(self), name: "feedom")
        installScript(for: isGuest ? nil : session)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground
        #if DEBUG
        if #available(iOS 16.4, *) { webView.isInspectable = true }
        #endif

        observations = [
            webView.observe(\.canGoBack, options: [.new]) { [weak self] view, _ in
                MainActor.assumeIsolated { self?.canGoBack = view.canGoBack }
            },
            webView.observe(\.isLoading, options: [.new]) { [weak self] view, _ in
                MainActor.assumeIsolated { self?.isLoading = view.isLoading }
            },
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
                MainActor.assumeIsolated { self?.progress = view.estimatedProgress }
            },
        ]

        webView.load(URLRequest(url: Self.startURL))
        #if DEBUG
        scheduleDebugDump()
        #endif
    }

    #if DEBUG
    /// Debug-only: -feedomDump "<js>" writes the script's result to tmp/feedom-dump.txt after a delay.
    private func scheduleDebugDump() {
        guard let script = UserDefaults.standard.string(forKey: "feedomDump") else { return }
        let delay = UserDefaults.standard.double(forKey: "feedomDumpDelay")
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(delay > 0 ? delay : 12))
            guard let self else { return }
            var text = "nil"
            do {
                let result = try await self.webView.evaluateJavaScript(script)
                text = String(describing: result ?? "nil")
            } catch { text = "error: \(error)" }
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("feedom-dump.txt")
            try? text.write(to: url, atomically: true, encoding: .utf8)
        }
    }
    #endif

    private static var startURL: URL {
        #if DEBUG
        if let raw = UserDefaults.standard.string(forKey: "feedomURL"), let url = URL(string: raw) { return url }
        #endif
        return home
    }

    /// Called whenever the running mode changes (start, End now, timer end).
    func apply(_ session: ActiveSession?) {
        let session = isGuest ? nil : session
        guard (session?.id ?? "none") != appliedKey else { return }
        installScript(for: session)
        webView.evaluateJavaScript("window.__feedom && window.__feedom.set(\(Self.stateJSON(session)));")
    }

    func goHome() { loadError = nil; webView.load(URLRequest(url: Self.home)) }
    func retry() {
        loadError = nil
        if let failedURL {
            webView.load(URLRequest(url: failedURL))
        } else if webView.url == nil {
            goHome()
        } else {
            webView.reload()
        }
    }

    func pauseMedia() {
        webView.pauseAllMediaPlayback(completionHandler: nil)
    }
    func goBack() { if webView.canGoBack { webView.goBack() } }
    func reload() { webView.reload() }

    private func installScript(for session: ActiveSession?) {
        appliedKey = session?.id ?? "none"
        let controller = webView.configuration.userContentController
        controller.removeAllUserScripts()
        let source = "window.__feedomInit = \(Self.stateJSON(session));\n" + FeedomScript.source
        controller.addUserScript(WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: true))
    }

    private static let topicsJSON: String = {
        let data = (try? JSONEncoder().encode(Topics.all)) ?? Data("[]".utf8)
        return String(decoding: data, as: UTF8.self)
    }()

    static func stateJSON(_ session: ActiveSession?) -> String {
        guard let session else { return "{\"mode\":null}" }
        return "{\"mode\":\"\(session.mode.rawValue)\",\"session\":\"\(session.id)\",\"topics\":\(topicsJSON)}"
    }

    fileprivate func receive(_ body: Any) {
        guard let dict = body as? [String: Any], let type = dict["type"] as? String else { return }
        if type == "toast", let text = dict["text"] as? String {
            let mode = (dict["mode"] as? String).flatMap(Mode.init(rawValue:))
            toast = Toast(text: text, symbol: mode?.symbol ?? "info.circle.fill", mode: mode)
        }
    }
}

extension Browser: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        loadError = nil
        failedURL = nil
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        showError(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        showError(error)
    }

    private func showError(_ error: Error) {
        let nsError = error as NSError
        // Cancelled loads (a new tap before the old page finished) and our own blocked app links aren't errors.
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { return }
        if nsError.domain == "WebKitErrorDomain" && nsError.code == 102 { return }
        failedURL = (nsError.userInfo[NSURLErrorFailingURLErrorKey] as? URL) ?? webView.url
        switch nsError.code {
        case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost, NSURLErrorDataNotAllowed:
            loadError = "You're offline. Connect to Wi-Fi or cellular and try again."
        case NSURLErrorTimedOut:
            loadError = "YouTube is taking too long to answer. Try again in a moment."
        default:
            loadError = "YouTube didn't load. Try again in a moment."
        }
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        // Links that want a new window open in place.
        if navigationAction.targetFrame == nil { webView.load(navigationAction.request) }
        return nil
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let url = navigationAction.request.url, let scheme = url.scheme?.lowercased() else { return .allow }
        // App links (vnd.youtube:, intent:, itms-apps:) would leave Feedom and skip the mode.
        if scheme == "http" || scheme == "https" || scheme == "about" || scheme == "blob" || scheme == "data" {
            return .allow
        }
        if scheme.hasPrefix("vnd.youtube") || scheme == "youtube" || scheme == "intent" || scheme.hasPrefix("itms") {
            toast = Toast(text: "YouTube stays inside Feedom so your mode keeps working.",
                          symbol: "lock.shield.fill", mode: nil)
        }
        return .cancel
    }
}

/// Avoids a retain cycle between the content controller and the browser.
private final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: Browser?
    init(_ target: Browser) { self.target = target }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        let body = message.body
        MainActor.assumeIsolated { target?.receive(body) }
    }
}

struct WebViewContainer: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
