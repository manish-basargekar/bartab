import AppKit
import WebKit

/// Injected into every page before its own scripts run. Records the page's Media Session
/// handlers so media keys can call them, and exposes play state for Now Playing.
let mediaHookJS = """
(() => {
  const H = {};
  const ms = navigator.mediaSession;
  if (ms && ms.setActionHandler) {
    const orig = ms.setActionHandler.bind(ms);
    ms.setActionHandler = (a, h) => { H[a] = h; try { return orig(a, h); } catch (e) {} };
  }
  const media = () => { const all = [...document.querySelectorAll('video,audio')]; return all.find(e => !e.paused) || all[0]; };
  window.__bartab = (cmd) => {
    const m = media();
    if (cmd === 'toggle') {
      if (m && !m.paused) { H.pause ? H.pause({ action: 'pause' }) : m.pause(); }
      else if (H.play) H.play({ action: 'play' });
      else if (m) m.play();
    }
    if (cmd === 'next' && H.nexttrack) H.nexttrack({ action: 'nexttrack' });
    if (cmd === 'prev' && H.previoustrack) H.previoustrack({ action: 'previoustrack' });
  };
  window.__bartabState = () => {
    const m = media(), md = ms && ms.metadata;
    return JSON.stringify({ t: md ? md.title : '', a: md ? md.artist : '', p: !!(m && !m.paused),
      d: m && isFinite(m.duration) ? m.duration : 0, c: m ? m.currentTime : 0 });
  };
})();
"""

/// Hides page scrollbars, which otherwise show as a grey strip when a mouse is connected.
let hideScrollbarsJS = """
(() => { const s = document.createElement('style');
  s.textContent = 'html{scrollbar-width:none}::-webkit-scrollbar{width:0!important;height:0!important}';
  document.documentElement.appendChild(s); })();
"""

struct NowPlaying: Decodable, Equatable {
    let t: String, a: String, p: Bool, d: Double, c: Double
}

/// One site: its menu bar icon, its popover and its web view (with its own cookies and storage).
@MainActor
final class SiteBar: NSObject, WKNavigationDelegate, WKUIDelegate {
    private(set) var site: Site
    let web: WKWebView
    let item: NSStatusItem
    let popover = NSPopover()
    private(set) var now: NowPlaying?
    private var shownPlaying = false
    private var timer: Timer?
    unowned let app: AppDelegate

    init(site: Site, app: AppDelegate) {
        self.site = site
        self.app = app
        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = WKWebsiteDataStore(forIdentifier: site.id)
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.userContentController.addUserScript(WKUserScript(source: mediaHookJS, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        cfg.userContentController.addUserScript(WKUserScript(source: hideScrollbarsJS, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        web = WKWebView(frame: NSRect(x: 0, y: 0, width: site.width, height: site.height), configuration: cfg)
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()

        web.navigationDelegate = self
        web.uiDelegate = self
        web.allowsBackForwardNavigationGestures = true
        web.customUserAgent = site.identity.userAgent
        web.pageZoom = site.zoom

        let vc = NSViewController()
        vc.view = web
        popover.contentViewController = vc
        popover.contentSize = NSSize(width: site.width, height: site.height)
        popover.behavior = .transient
        popover.animates = false

        item.autosaveName = "site-" + site.id.uuidString
        item.button?.image = barIcon(site.icon)
        item.button?.toolTip = site.name
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])

        loadHome()
        updateTimer()
    }

    func apply(_ new: Site) {
        let old = site
        site = new
        if old.icon != new.icon { item.button?.image = barIcon(new.icon, playing: shownPlaying) }
        if old.name != new.name { updateTooltip() }
        if old.width != new.width || old.height != new.height {
            popover.contentSize = NSSize(width: new.width, height: new.height)
        }
        if old.zoom != new.zoom { web.pageZoom = new.zoom }
        if old.identity != new.identity {
            web.customUserAgent = new.identity.userAgent
            web.reload()
        }
        if old.url != new.url { loadHome() }
        if old.media != new.media { updateTimer() }
    }

    func remove() {
        timer?.invalidate()
        popover.performClose(nil)
        web.stopLoading()
        web.pauseAllMediaPlayback(completionHandler: nil)
        NSStatusBar.system.removeStatusItem(item)
    }

    func loadHome() {
        guard let url = URL(string: normalizedURL(site.url)) else { return }
        web.load(URLRequest(url: url))
    }

    // MARK: popover

    @objc private func clicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            app.showMenu(for: self)
        } else if popover.isShown {
            popover.performClose(nil)
        } else {
            show()
        }
    }

    func show() {
        guard let button = item.button else { return }
        app.active = self
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    // MARK: media

    func control(_ cmd: String) {
        let selector: String? = switch cmd {
        case "toggle": site.controls?.play
        case "next": site.controls?.next
        default: site.controls?.prev
        }
        if let selector {
            web.evaluateJavaScript("document.querySelector('\(selector)')?.click()", completionHandler: nil)
        } else {
            web.evaluateJavaScript("window.__bartab && window.__bartab('\(cmd)')", completionHandler: nil)
        }
    }

    private func updateTimer() {
        timer?.invalidate()
        timer = nil
        guard site.media else {
            now = nil
            setPlayingIcon(false)
            return
        }
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
    }

    private func poll() {
        web.evaluateJavaScript("window.__bartabState ? window.__bartabState() : ''") { [weak self] result, _ in
            MainActor.assumeIsolated {
                guard let self, let s = result as? String, let data = s.data(using: .utf8),
                      let np = try? JSONDecoder().decode(NowPlaying.self, from: data) else { return }
                self.now = np
                self.setPlayingIcon(np.p)
                self.updateTooltip()
                self.app.mediaChanged(self)
            }
        }
    }

    private func setPlayingIcon(_ playing: Bool) {
        guard playing != shownPlaying else { return }
        shownPlaying = playing
        item.button?.image = barIcon(site.icon, playing: playing)
    }

    private func updateTooltip() {
        if let np = now, !np.t.isEmpty {
            item.button?.toolTip = np.t + (np.a.isEmpty ? "" : " — " + np.a)
        } else {
            item.button?.toolTip = site.name
        }
    }

    // MARK: navigation

    /// Links that open a new window. Sign-in pop-ups ("Continue with Google" and the like) get a real
    /// pop-up window so they can report back to the page; same-site links load here; the rest go to the browser.
    private var popups: [NSWindow] = []

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard action.targetFrame == nil, let url = action.request.url else { return nil }
        if isSignIn(url) || url.absoluteString == "about:blank" {
            let popup = WKWebView(frame: NSRect(x: 0, y: 0, width: 480, height: 640), configuration: configuration)
            popup.customUserAgent = site.identity.userAgent
            popup.uiDelegate = self
            let w = NSWindow(contentRect: popup.frame, styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
            w.contentView = popup
            w.title = site.name
            w.isReleasedWhenClosed = false
            w.level = .floating
            w.center()
            w.makeKeyAndOrderFront(nil)
            popups.append(w)
            return popup
        }
        if isSameSite(url) { webView.load(action.request) } else { NSWorkspace.shared.open(url) }
        return nil
    }

    func webViewDidClose(_ webView: WKWebView) {
        popups.removeAll { w in
            guard w.contentView === webView else { return false }
            w.close()
            return true
        }
    }

    private func isSignIn(_ url: URL) -> Bool {
        let s = url.absoluteString.lowercased()
        return ["accounts.google.", "appleid.apple.", "login.", "auth.", "oauth", "signin", "sign-in", "sso"].contains { s.contains($0) }
    }

    private func isSameSite(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased() else { return false }
        let home = URL(string: normalizedURL(site.url))?.host?.lowercased() ?? ""
        let base = home.split(separator: ".").suffix(2).joined(separator: ".")
        return host.hasSuffix(base) || host.hasSuffix("google.com")
    }
}
