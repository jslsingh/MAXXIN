# drops for iPhone (app + widgets)

This is a small native iPhone app that runs your drops page offline and adds real **home-screen and lock-screen widgets** you can tick without opening the app.

Needs: a Mac with **Xcode 15 or newer**, an iPhone on **iOS 17+**, and an Apple ID (free works for your own phone; the **Apple Developer Program, $99/yr**, is needed for the App Store and TestFlight).

## 1. Make the Xcode project (2 minutes)
1. Install XcodeGen once: open Terminal and run `brew install xcodegen` (get Homebrew from brew.sh if you don't have it).
2. In Terminal: `cd` into this `Drops` folder, then run `xcodegen`.
3. Open the new **Drops.xcodeproj**.

## 2. Signing
1. Click the blue **Drops** project → target **Drops** → **Signing & Capabilities** → tick *Automatically manage signing* → choose your **Team**.
2. Do the same for target **DropsWidget**.
3. Both targets already ask for the App Group `group.app.drops`. If Xcode says that name is taken, change it to something like `group.yourname.drops` in **both** targets **and** in `Shared/HabitStore.swift` (`static let group`). Also change the bundle IDs (`app.drops.ios`) to your own if needed.

## 3. Run
Plug in your iPhone, pick it at the top of Xcode, press ▶︎. On first run, trust the developer in iPhone Settings → General → VPN & Device Management.

## 4. Add the widgets
Long-press the home screen → **Edit → Add Widget** → search **drops** → small, medium or large. For the lock screen: long-press the lock screen → **Customise → Lock Screen** → add drops.

## How it works
- The app shows `DropsApp/Web/index.html` (your drops page, offline).
- Every time drops saves, the page sends your habits to the app, which stores them in the shared App Group and refreshes the widgets.
- Tapping a habit on a widget ticks it right there (iOS 17 interactive widgets). The next time you open drops, those ticks are applied to the page.
- Widgets reset at midnight on their own.

## Updating the page
Replace `DropsApp/Web/index.html` with the newest DROPS.html (rename it to index.html), then run again.
