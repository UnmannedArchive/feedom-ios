import SwiftUI

/// A small "Open the YouTube app" link. iPhone apps can't change other apps, so a running
/// mode only works on YouTube inside Feedom: if one is on, say so before leaving.
struct YouTubeAppLink: View {
    var mode: Mode?
    var watchInFeedom: () -> Void

    @Environment(\.openURL) private var openURL
    @Environment(FeedomStore.self) private var store
    @State private var confirming = false

    private static let app = URL(string: "youtube://")!
    private static let appStore = URL(string: "https://apps.apple.com/app/id544007664")!

    var body: some View {
        Button {
            if mode == nil { open() } else { confirming = true }
        } label: {
            Label("Open the YouTube app instead", systemImage: "arrow.up.forward.app")
                .scaledFont(15, .semibold)
                .foregroundStyle(mode?.accent ?? Neutral.accent)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .confirmationDialog(
            "\(mode?.label ?? "Your mode") won't work in the YouTube app",
            isPresented: $confirming, titleVisibility: .visible
        ) {
            Button("Watch in Feedom", action: watchInFeedom)
            Button("Open the YouTube app anyway") {
                store.allowYouTubeAppForCurrentSession()
                open()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("iPhone apps can't change other apps, so Feedom can only change YouTube inside Feedom. Your timer keeps running either way.")
        }
    }

    private func open() {
        // youtube:// opens the app if it's installed; otherwise show it in the App Store.
        openURL(Self.app) { accepted in
            if !accepted { openURL(Self.appStore) }
        }
    }
}
