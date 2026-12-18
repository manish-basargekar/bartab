# Bartab

Pin any website to your Mac's menu bar. Each site gets its own icon and opens as a small panel
under it, like a menu bar app. Music keeps playing when the panel is closed.

Comes with templates for YouTube Music, YouTube, SoundCloud, ChatGPT, Claude, Gemini, WhatsApp,
Gmail, Google Calendar, Google Keep, Notion and Google Translate, or type any address.

## Install

1. Unzip `Bartab.zip` and drag **Bartab** into your Applications folder.
2. Open it. macOS will say it can't check the app for malware, because Bartab isn't signed with
   an Apple Developer ID. Click **Done**, then open **System Settings → Privacy & Security**, scroll
   down to "Bartab was blocked" and click **Open Anyway**. You only do this once.
3. A short welcome walks you through picking sites and turning on Open at Login.

Needs macOS 14 (Sonoma) or later. Works on Apple Silicon and Intel Macs.

## Using it

- **Left click** a site's icon to open or close it. **Right click** for its menu: reload, open in
  browser, edit, settings, open at login, quit.
- **⌘−, ⌘= and ⌘0** zoom the open panel. **⌘R** reloads, **⌘W** closes.
- Each site has its own sign-in, so you can add the same site twice for two accounts.
- For music and video sites, turn on **Media controls**: the play/pause and skip keys control it, the
  song shows in Control Center, and the icon fills in while it plays.
- To open Settings again, right click any icon, or open Bartab from Applications.

## Notes

- Sites run in Safari's engine (WebKit), so a site that works in Safari works here. Sites that need
  Chrome-only features or Widevine DRM (Spotify's web player, Netflix) may not play.
- Sign-in pop-ups ("Continue with Google") open in a small window and close by themselves.
- Settings are saved in `~/Library/Application Support/Bartab/sites.json`.

## Build from source

Needs the Xcode Command Line Tools (`xcode-select --install`), not Xcode.

```sh
./build.sh          # Apple Silicon + Intel, installs to ~/Applications, zips dist/Bartab.zip
./build.sh --fast   # this Mac only, no zip
swift tools/make-icon.swift   # redraws the app icon
```

The website is `site/` (one static page). `./build.sh` copies the latest `Bartab.zip` into it for the
download button, so deploy the folder as-is to any static host.
