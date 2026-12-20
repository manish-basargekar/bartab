// Bartab: pin any website to the Mac menu bar.
// Each site gets its own menu bar icon and a popover showing the page in a WKWebView, with its own
// cookies. It's a native web view, not an iframe, so sites that refuse to be embedded still work.
import AppKit
import SwiftUI
import MediaPlayer
import ServiceManagement

/// A menu item that runs a closure.
final class ActionItem: NSMenuItem {
    private var handler: () -> Void = {}
    convenience init(_ title: String, key: String = "", _ handler: @escaping () -> Void) {
        self.init(title: title, action: #selector(fire), keyEquivalent: key)
        self.handler = handler
        target = self
    }
    @objc private func fire() { handler() }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = SiteStore()
    var bars: [UUID: SiteBar] = [:]
    weak var active: SiteBar?      // last popover opened, for ⌘R, ⌘W and zoom
    weak var mediaBar: SiteBar?    // last site that played, for media keys
    private var fallback: NSStatusItem?
    private var settingsWindow: NSWindow?
    private var welcomeWindow: NSWindow?

    func applicationDidFinishLaunching(_ note: Notification) {
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--shots"), i + 1 < args.count {
            Shots.run(into: URL(fileURLWithPath: args[i + 1]))
            return
        }
        if let i = args.firstIndex(of: "--grab"), i + 1 < args.count {
            Grab.run(URL(fileURLWithPath: args[i + 1]))
            return
        }
        buildMainMenu()
        setUpRemoteCommands()
        store.onChange = { [weak self] in self?.sync() }
        sync()
        if !UserDefaults.standard.bool(forKey: "onboarded") || args.contains("--onboarding") { openWelcome() }
        else if args.contains("--settings") { openSettings() }
        if let i = args.firstIndex(of: "--show"), i + 1 < args.count,
           let bar = bars.values.first(where: { $0.site.name == args[i + 1] }) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { bar.show() }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        openSettings()   // opening Bartab again from Finder or Spotlight shows Settings
        return false
    }

    /// Makes the menu bar match the store: adds, updates and removes sites.
    func sync() {
        for site in store.sites {
            if let bar = bars[site.id] {
                if bar.site != site { bar.apply(site) }
            } else {
                bars[site.id] = SiteBar(site: site, app: self)
            }
        }
        for (id, bar) in bars where !store.sites.contains(where: { $0.id == id }) {
            bar.remove()
            bars[id] = nil
        }
        // With no sites there'd be nothing to click, so show Bartab's own icon, which opens Settings.
        if store.sites.isEmpty, fallback == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            item.button?.image = barIcon("square.grid.2x2")
            item.button?.toolTip = "Bartab"
            item.button?.target = self
            item.button?.action = #selector(openSettingsAction)
            fallback = item
        } else if !store.sites.isEmpty, let item = fallback {
            NSStatusBar.system.removeStatusItem(item)
            fallback = nil
        }
    }

    // MARK: menus

    func showMenu(for bar: SiteBar) {
        let menu = NSMenu()
        if bar.site.media {
            let np = bar.now
            let title = np.map { $0.t.isEmpty ? "Nothing playing" : ($0.p ? "▶ " : "❚❚ ") + $0.t + ($0.a.isEmpty ? "" : " — " + $0.a) }
            let now = NSMenuItem(title: title ?? "Nothing playing", action: nil, keyEquivalent: "")
            now.isEnabled = false
            menu.addItem(now)
            menu.addItem(.separator())
            menu.addItem(ActionItem("Play / Pause") { bar.control("toggle") })
            menu.addItem(ActionItem("Next") { bar.control("next") })
            menu.addItem(ActionItem("Previous") { bar.control("prev") })
            menu.addItem(.separator())
        }
        menu.addItem(ActionItem("Home") { bar.loadHome() })
        menu.addItem(ActionItem("Reload") { bar.web.reload() })
        menu.addItem(ActionItem("Open in Browser") {
            if let url = bar.web.url ?? URL(string: normalizedURL(bar.site.url)) { NSWorkspace.shared.open(url) }
        })
        menu.addItem(.separator())
        menu.addItem(ActionItem("Edit \(bar.site.name)…") { [weak self] in self?.openSettings(select: bar.site.id) })
        menu.addItem(ActionItem("Settings…", key: ",") { [weak self] in self?.openSettings() })
        let login = ActionItem("Open at Login") { Self.toggleLogin() }
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)
        menu.addItem(ActionItem("Quit Bartab", key: "q") { NSApp.terminate(nil) })

        bar.item.menu = menu
        bar.item.button?.performClick(nil)
        bar.item.menu = nil
    }

    /// Hidden app menu: makes ⌘C/⌘V/⌘A work in pages, plus ⌘R, ⌘W, ⌘, and zoom.
    private func buildMainMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        main.addItem(appItem)
        let app = NSMenu()
        app.addItem(ActionItem("Settings…", key: ",") { [weak self] in self?.openSettings() })
        app.addItem(ActionItem("Reload", key: "r") { [weak self] in self?.active?.web.reload() })
        app.addItem(ActionItem("Close", key: "w") { [weak self] in
            if let key = NSApp.keyWindow, key === self?.settingsWindow || key === self?.welcomeWindow { key.close() } else { self?.active?.popover.performClose(nil) }
        })
        app.addItem(ActionItem("Zoom In", key: "=") { [weak self] in self?.zoom(0.05) })
        app.addItem(ActionItem("Zoom Out", key: "-") { [weak self] in self?.zoom(-0.05) })
        app.addItem(ActionItem("Default Zoom", key: "0") { [weak self] in self?.zoom(nil) })
        app.addItem(ActionItem("Quit Bartab", key: "q") { NSApp.terminate(nil) })
        appItem.submenu = app

        let editItem = NSMenuItem()
        main.addItem(editItem)
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit
        NSApp.mainMenu = main
    }

    /// Changes the open site's zoom through the store, so it's saved. nil resets to the template's zoom.
    private func zoom(_ step: Double?) {
        guard let bar = active, bar.popover.isShown, let i = store.index(of: bar.site.id) else { return }
        let fallbackZoom = templates.first { $0.url == bar.site.url }?.zoom ?? 0.85
        let z = step.map { min(1.5, max(0.5, ((store.sites[i].zoom + $0) * 100).rounded() / 100)) } ?? fallbackZoom
        store.sites[i].zoom = z
    }

    static func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch { NSSound.beep() }
    }

    func openWelcome() {
        let args = CommandLine.arguments
        let start = args.firstIndex(of: "--onboarding").flatMap { i in i + 1 < args.count ? Int(args[i + 1]) : nil } ?? 0
        let view = Onboarding(finish: { [weak self] picked in self?.finishWelcome(picked) }, startStep: start)
        let w = NSWindow(contentViewController: NSHostingController(rootView: view))
        w.styleMask = [.titled, .closable, .fullSizeContentView]
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isReleasedWhenClosed = false
        w.center()
        welcomeWindow = w
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
    }

    /// Adds the picked sites, skipping any address already added (or picked twice), then opens the first
    /// so it's clear where it lives.
    private func finishWelcome(_ picked: [Site]) {
        UserDefaults.standard.set(true, forKey: "onboarded")
        welcomeWindow?.close()
        welcomeWindow = nil
        var new: [Site] = []
        for t in picked where store.existing(t.url) == nil && !new.contains(where: { siteKey($0.url) == siteKey(t.url) }) {
            new.append(t.fresh())
        }
        store.sites.append(contentsOf: new)
        if let first = new.first ?? store.sites.first, let bar = bars[first.id] {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { bar.show() }
        }
    }

    @objc func openSettingsAction() { openSettings() }

    func openSettings(select: UUID? = nil) {
        if settingsWindow == nil {
            let host = NSHostingController(rootView: SettingsView(store: store, selection: select))
            host.sizingOptions = []
            let w = NSWindow(contentViewController: host)
            w.title = "Bartab"
            w.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            w.setContentSize(NSSize(width: 780, height: 560))
            w.isReleasedWhenClosed = false
            w.center()
            settingsWindow = w
        } else if let select {
            (settingsWindow?.contentViewController as? NSHostingController<SettingsView>)?.rootView = SettingsView(store: store, selection: select)
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    // MARK: media keys and Now Playing

    private func setUpRemoteCommands() {
        let c = MPRemoteCommandCenter.shared()
        func on(_ cmd: MPRemoteCommand, _ f: @escaping @MainActor (SiteBar) -> Void) {
            cmd.isEnabled = true
            cmd.addTarget { [weak self] _ in
                DispatchQueue.main.async {
                    MainActor.assumeIsolated {
                        guard let self, let bar = self.mediaBar ?? self.bars.values.first(where: { $0.site.media }) else { return }
                        f(bar)
                    }
                }
                return .success
            }
        }
        on(c.togglePlayPauseCommand) { $0.control("toggle") }
        on(c.playCommand) { if $0.now?.p != true { $0.control("toggle") } }
        on(c.pauseCommand) { if $0.now?.p == true { $0.control("toggle") } }
        on(c.nextTrackCommand) { $0.control("next") }
        on(c.previousTrackCommand) { $0.control("prev") }
    }

    func mediaChanged(_ bar: SiteBar) {
        guard let np = bar.now else { return }
        if np.p { mediaBar = bar }
        guard mediaBar === bar, !np.t.isEmpty else { return }
        let center = MPNowPlayingInfoCenter.default()
        center.nowPlayingInfo = [
            MPMediaItemPropertyTitle: np.t,
            MPMediaItemPropertyArtist: np.a,
            MPMediaItemPropertyPlaybackDuration: np.d,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: np.c,
            MPNowPlayingInfoPropertyPlaybackRate: np.p ? 1.0 : 0.0,
        ]
        center.playbackState = np.p ? .playing : .paused
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
