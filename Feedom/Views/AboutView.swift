import SwiftUI
import WebKit

/// How Feedom works, privacy, and a way to sign out of YouTube.
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var confirmClear = false
    @State private var cleared = false
    var replayIntro: () -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        FeedomMark(size: 54)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Feedom").scaledFont(22, .bold)
                            Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")")
                                .scaledFont(14, .medium)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 6)
                }

                Section("How it works") {
                    InfoRow(symbol: "hand.tap.fill", tint: Neutral.accent,
                            title: "Pick a mode",
                            text: "Choose Relax, Discover or Accessibility and how long it lasts. You see every change before it starts.")
                    InfoRow(symbol: "play.rectangle.fill", tint: Color(hex: 0xE62117),
                            title: "Watch YouTube in Feedom",
                            text: "The mode works on YouTube inside Feedom. Sign in from YouTube's You tab to see your own feed.")
                    InfoRow(symbol: "timer", tint: Mode.relax.accent,
                            title: "It turns itself off",
                            text: "When the timer ends (or you tap End now), YouTube goes back to how it was. The countdown also shows on your Lock Screen.")
                }

                Section("The YouTube app") {
                    InfoRow(symbol: "arrow.uturn.backward.circle.fill", tint: Color(hex: 0xE62117),
                            title: "Get sent back to Feedom",
                            text: "iPhone apps can't change other apps. You can make the YouTube app send you to Feedom while a mode is on.")
                    NavigationLink {
                        RedirectSetupView()
                    } label: {
                        Label("Set it up", systemImage: "gearshape.fill")
                    }
                }

                Section("Privacy") {
                    InfoRow(symbol: "lock.shield.fill", tint: Mode.accessibility.accent,
                            title: "Everything stays on this iPhone",
                            text: "No Feedom account, no analytics, no data sent anywhere. Guest sessions keep nothing at all.")
                    Button(role: .destructive) {
                        confirmClear = true
                    } label: {
                        Label(cleared ? "Signed out and cleared" : "Sign out of YouTube and clear its data",
                              systemImage: cleared ? "checkmark.circle.fill" : "trash")
                    }
                    .disabled(cleared)
                }

                Section {
                    Button {
                        dismiss()
                        replayIntro()
                    } label: {
                        Label("Show the intro again", systemImage: "sparkles")
                    }
                }

                Section {
                    Text("Feedom started as “Modes, not Settings”, a Chrome extension made by Team Pumpkin Streusel for IDSN 540 at USC. This is the iPhone version.")
                        .scaledFont(14, .regular)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("About Feedom")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.fontWeight(.semibold)
                }
            }
            .confirmationDialog("Sign out of YouTube?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Sign out and clear", role: .destructive) { clearWebsiteData() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This signs you out of YouTube in Feedom and clears its history, cookies and saved settings on this iPhone. It can't be undone.")
            }
        }
    }

    private func clearWebsiteData() {
        let store = WKWebsiteDataStore.default()
        store.removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast) {
            cleared = true
        }
    }
}

private struct InfoRow: View {
    var symbol: String
    var tint: Color
    var title: String
    var text: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .scaledFont(16, .semibold)
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(tint))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).scaledFont(16, .semibold)
                Text(text).scaledFont(14, .regular).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}
