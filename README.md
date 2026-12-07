# Feedom for iPhone

Feedom changes how YouTube treats you with one tap. You pick a mode, see exactly what it will change, and confirm. The mode turns itself off when its timer ends.

This is the iPhone version of Feedom. Feedom started as *Modes, not Settings*, a Chrome extension our team (Team Pumpkin Streusel) built for IDSN 540 at USC. The Chrome extension is at [ShuaiBai-usc/feedom](https://github.com/ShuaiBai-usc/feedom). This app uses the extension's modes, wording and colors.

<p>
<img src="docs/screenshots/1-home.jpg" width="150" alt="Home: pick a mode">
<img src="docs/screenshots/2-how-long.jpg" width="150" alt="How long?">
<img src="docs/screenshots/3-preview.jpg" width="150" alt="Exactly what will change">
<img src="docs/screenshots/4-running.jpg" width="150" alt="Relax is on, with a countdown">
<img src="docs/screenshots/5-discover.jpg" width="150" alt="Discover on YouTube">
<img src="docs/screenshots/6-relax.jpg" width="150" alt="Relax on a video: comments hidden">
</p>

## The modes

| Mode | What it changes on YouTube |
|---|---|
| **Relax** | Hides Shorts and comments, and turns autoplay off |
| **Discover** | Replaces the home feed with 8 topics you don't usually watch. Each one opens search results, and Shuffle gives you 8 new topics |
| **Accessibility** | Turns captions on for every video that has them and makes the caption text larger |
| **Guest** | Opens a private, signed-out YouTube for a friend. Nothing they watch is kept |

You can run a mode for 1 minute (for demos), 30 minutes, 1 hour, 2 hours, or until midnight. While a mode is on:

- The countdown shows in Feedom, on your Lock Screen and in the Dynamic Island.
- **+15 min** keeps the mode on longer, and **End now** turns it off right away. Both work from the Lock Screen too.
- When the time is up you get a notification. YouTube goes back to how it was, including autoplay and captions.

Long-press the Feedom icon on your Home Screen to jump straight to Relax, Discover or Accessibility.

## Put Feedom on your iPhone

It takes about 10 minutes the first time. You need:

- a Mac with **Xcode** (free in the Mac App Store)
- your iPhone (iOS 18 or newer) and its cable
- an Apple ID (a free one works)

1. **Download the code.** On this page, click the green **Code** button, then **Download ZIP**, and unzip it.
2. **Open the project.** Double-click `Feedom.xcodeproj`. Xcode opens.
3. **Sign in to Xcode.** In the menu bar, go to **Xcode › Settings › Accounts**, click **+**, choose **Apple ID** and sign in.
4. **Pick your team.** In Xcode's left sidebar, click the blue **Feedom** project at the top. Then:
   - Under **Targets**, click **Feedom**, open the **Signing & Capabilities** tab, and set **Team** to *Your Name (Personal Team)*.
   - Click the **FeedomWidgets** target and set the same Team.

   You don't need to change anything else. The app ID adds your team's ID automatically, so it's unique to you.
5. **Connect your iPhone.** Plug it in, unlock it, and tap **Trust** if it asks. If you've never run an app from Xcode before, turn on **Settings › Privacy & Security › Developer Mode** on the iPhone (it restarts).
6. **Run it.** At the top of the Xcode window, pick your iPhone as the device. Then press the **▶** button (or ⌘R).
7. **Trust the app.** The first time, the iPhone says "Untrusted Developer". Go to **Settings › General › VPN & Device Management**, tap your Apple ID and tap **Trust**. Then open Feedom.

With a free Apple ID, apps you install this way stop opening after 7 days. When that happens, plug the iPhone in and press ▶ again. Your settings stay.

## Using it

1. Open Feedom and pick a mode.
2. Choose how long, tap **See what will change**, then **Confirm**.
3. YouTube opens inside Feedom with the mode on. Tap the colored pill at the top to get back to Feedom.

The modes work on YouTube *inside Feedom*. They can't change the separate YouTube app, because iPhone apps aren't allowed to change other apps. To see your own feed, sign in from YouTube's **You** tab inside Feedom. If Google won't let you sign in there, every mode still works signed out.

## Privacy

Everything stays on the iPhone. There's no Feedom account, no analytics, and nothing is sent anywhere except YouTube itself. Guest sessions use a private browser that keeps nothing. To sign out of YouTube and clear its data, tap the **ⓘ** button on the home screen.

## Known limits

- YouTube changes its mobile site often. If a part of the page moves, a mode might stop hiding it until the selectors are updated. The selectors are grouped at the top of `Feedom/Web/FeedomScript.swift`.
- Videos with no captions at all can't have captions turned on.
- Captions and autoplay only show up during real playback, so they have to be checked on a real iPhone; the Xcode simulator doesn't play YouTube video.

## How the code is organized

```
Feedom/                     the app
  FeedomApp.swift           app entry, quick actions, notifications
  Model/FeedomStore.swift   running mode, timer, +15 min, notification, Live Activity
  Model/Topics.swift        Discover's topic list (same as the extension's topics.js)
  Views/                    Home, How long?, Preview, Guest, running card, intro, About
  Web/Browser.swift         the YouTube browser (WKWebView)
  Web/FeedomScript.swift    the script that runs inside YouTube and applies each mode
Shared/                     used by the app and the widget: modes, Live Activity, intents
FeedomWidgets/              Lock Screen and Dynamic Island countdown
Config.xcconfig             the app ID
_assets/                    icon generator and debug helpers
```

Built with SwiftUI and WebKit. There are no third-party libraries.
