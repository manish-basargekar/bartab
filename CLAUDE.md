# Bartab: notes for agents

Pin any website to the menu bar. Grew out of `../ytm-bar` (YouTube Music only) on 2026-12-18;
meant to be shared as a zip, so the README is written for friends installing it.

- Swift 6.1 Command Line Tools only, no Xcode, no SwiftPM: `./build.sh` runs `swiftc -swift-version 5`
  over `Sources/*.swift` twice (arm64 + x86_64) and `lipo`s them. `--fast` builds arm64 only.
  Minimum macOS 14 (needed for `WKWebsiteDataStore(forIdentifier:)`, one store per site).
- Files: `Model.swift` (Site, templates, SiteStore saving sites.json), `SiteBar.swift` (one status
  item + popover + WKWebView per site, media hook JS, sign-in pop-ups), `main.swift` (AppDelegate:
  syncs bars with the store, menus, media keys/Now Playing), `Settings.swift` (SwiftUI settings
  window: sidebar of sites, template gallery, per-site form), `Icons.swift` (menu bar icons; "ring" is
  drawn, the rest are SF Symbols), `Shots.swift` (test mode), `Onboarding.swift` (first-run welcome:
  intro, pick templates, how-to + open at login; shown until UserDefaults `onboarded` is true).
- `site/` is the one-page website (plain HTML/CSS on the ui-foundations reset and tokens). Its
  download button links `site/Bartab.zip`, which `./build.sh` refreshes; commit it with releases.
- Settings edits go through `SiteStore.sites`; its `didSet` saves and calls `AppDelegate.sync()`,
  which calls `SiteBar.apply` with the new Site. Change a site only through the store.
- Media: `mediaHookJS` wraps `navigator.mediaSession.setActionHandler` so media keys can call the
  page's own handlers. A template can override with CSS selectors in `controls` (YouTube Music does).
- Verify without clicking: `Bartab --shots <dir>` loads every template signed out and saves PNGs;
  `Bartab --settings` opens Settings; `Bartab --onboarding <0-2>` opens the welcome at a step; `Bartab --show "<site name>"` opens that site's panel.
- Not signed with a Developer ID (none on this Mac), so friends need Privacy & Security → Open
  Anyway once. Notarizing needs the $99/yr Apple Developer Program.
- Commit or publish only when Manish asks.
