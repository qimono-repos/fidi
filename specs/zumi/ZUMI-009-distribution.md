# ZUMI-009: Distribution, F-Droid and TestFlight

Status: draft
Milestone: M4
Depends on: ZUMI-004, ZUMI-008

## F-Droid (Android, Wear OS)

- F-Droid accepts only free software without proprietary Google libraries,
  and builds the app from source on its own servers. ZUMI qualifies by design
  (AGPL, no Firebase, polling).
- Needs: fastlane metadata in `android/`, a reproducible build if we want our
  own signature honoured, Rust NDK build documented for F-Droid's recipe.
- Badge: the official "Get it on F-Droid" badge,
  `https://f-droid.org/badge/get-it-on.png` (SVG: `get-it-on.svg`), CC-BY-SA-3.0.
  It is meant for apps in the main F-Droid repository: use it only once ZUMI
  is listed; until then write "Coming soon to F-Droid" in plain text.

## TestFlight (iPhone, Apple Watch)

- Needs the Apple Developer Program membership.
- Apple publishes **no TestFlight badge**. Its marketing guidelines allow only
  the badge artwork Apple provides (the App Store badges) and forbid other
  Apple icons or logos. So: "iOS and watchOS beta on TestFlight" in plain
  text, no logo; the official "Download on the App Store" badge from
  `https://developer.apple.com/app-store/marketing/guidelines/` only once
  ZUMI is on the App Store.

## Acceptance criteria

- [ ] AC1 F-Droid build recipe merged (fdroiddata) and ZUMI listed.
- [ ] AC2 TestFlight build installed on the HQ iPhone and Apple Watch.
- [ ] AC3 No marketing material shows a store logo we are not entitled to.
