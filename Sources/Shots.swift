import AppKit
import WebKit

/// `Bartab --shots <dir>`: loads every template signed out, at its own size, zoom and identity,
/// and saves a PNG of each. For checking that templates still load. Exits when done.
@MainActor
enum Shots {
    static var keep: [Any] = []

    static func run(into dir: URL) {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var pending = templates.count
        for (i, t) in templates.enumerated() {
            let cfg = WKWebViewConfiguration()
            cfg.websiteDataStore = .nonPersistent()
            cfg.userContentController.addUserScript(WKUserScript(source: hideScrollbarsJS, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
            let web = WKWebView(frame: NSRect(x: 0, y: 0, width: t.width, height: t.height), configuration: cfg)
            web.customUserAgent = t.identity.userAgent
            web.pageZoom = t.zoom
            let w = NSWindow(contentRect: NSRect(x: -5000 - Double(i) * 1000, y: 0, width: t.width, height: t.height),
                             styleMask: [.borderless], backing: .buffered, defer: false)
            w.contentView = web
            w.orderFrontRegardless()
            keep.append(contentsOf: [web, w])
            web.load(URLRequest(url: URL(string: t.url)!))
            DispatchQueue.main.asyncAfter(deadline: .now() + 12) {
                web.takeSnapshot(with: nil) { image, _ in
                    MainActor.assumeIsolated {
                        if let image, let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
                           let png = rep.representation(using: .png, properties: [:]) {
                            let name = String(format: "%02d-", i) + t.name.replacingOccurrences(of: " ", with: "-") + ".png"
                            try? png.write(to: dir.appendingPathComponent(name))
                        }
                        print(t.name, "→", web.url?.absoluteString ?? "no url")
                        pending -= 1
                        if pending == 0 { exit(0) }
                    }
                }
            }
        }
    }
}
