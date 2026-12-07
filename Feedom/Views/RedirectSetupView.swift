import SwiftUI

/// Step-by-step: make the YouTube app send you back to Feedom while a mode is on.
struct RedirectSetupView: View {
    @Environment(\.openURL) private var openURL

    private let steps: [(String, String)] = [
        ("Open the Shortcuts app", "Tap Automation at the bottom."),
        ("Tap +, then App", "The + is in the top right corner."),
        ("Pick YouTube", "Tap Choose, pick YouTube and tap Done. Leave Is Opened checked."),
        ("Tap Run Immediately", "Turn off Notify When Run if you see it, then tap Next."),
        ("Add Feedom's action", "Tap New Blank Automation, search for Feedom and tap Back to Feedom during a mode."),
        ("Tap Done", "That's it. You only do this once."),
    ]

    var body: some View {
        List {
            Section {
                Text("Feedom can't change the YouTube app. Instead, when you open the YouTube app while a mode is on, your iPhone brings you back to YouTube in Feedom, where the mode works. When no mode is on, the YouTube app opens like normal.")
                    .scaledFont(15, .regular)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
            }

            Section("Set it up once") {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 14) {
                        Text("\(index + 1)")
                            .scaledFont(15, .bold)
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(Neutral.accent))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(step.0).scaledFont(16, .semibold)
                            Text(step.1).scaledFont(14, .regular).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                    .accessibilityElement(children: .combine)
                }
            }

            Section {
                Button {
                    openURL(URL(string: "shortcuts://")!)
                } label: {
                    Label("Open Shortcuts", systemImage: "square.2.layers.3d.fill")
                        .scaledFont(16, .semibold)
                }
            } footer: {
                Text("To stop it, delete the automation in Shortcuts. Choosing Open the YouTube app anyway in Feedom also skips it until that mode ends. Needs iOS 26 or newer.")
            }
        }
        .navigationTitle("Use with the YouTube app")
        .navigationBarTitleDisplayMode(.inline)
    }
}
