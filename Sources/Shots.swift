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

/// `Bartab --grab <jobs.json>`: loads pages exactly as Bartab would (signed out), runs steps on them and saves
/// high-resolution PNGs. Made for the launch film, where the panels are real sites. Exits when done.
///
/// jobs.json: `[{"url", "width", "height", "zoom"?, "identity"? ("safari"|"iphone"), "scale"? (pixels per point,
/// default 4), "wait"? (seconds after load, default 8), "steps": [{"js"?, "wait"?, "shot"? (output path)}]}]`
@MainActor
enum Grab {
    struct Step: Decodable { var js: String?; var wait: Double?; var shot: String? }
    struct Job: Decodable {
        var url: String
        var width: Double
        var height: Double
        var zoom: Double?
        var identity: Identity?
        var scale: Double?
        var wait: Double?
        var steps: [Step]
    }

    static func run(_ file: URL) {
        guard let data = try? Data(contentsOf: file), let jobs = try? JSONDecoder().decode([Job].self, from: data) else {
            print("grab: can't read", file.path); exit(1)
        }
        Task { @MainActor in
            for job in jobs { await run(job) }
            exit(0)
        }
    }

    private static func run(_ job: Job) async {
        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .nonPersistent()
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.userContentController.addUserScript(WKUserScript(source: hideScrollbarsJS, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        let web = WKWebView(frame: NSRect(x: 0, y: 0, width: job.width, height: job.height), configuration: cfg)
        web.customUserAgent = (job.identity ?? .safari).userAgent
        web.pageZoom = job.zoom ?? 1
        let w = NSWindow(contentRect: NSRect(x: -6000, y: 0, width: job.width, height: job.height),
                         styleMask: [.borderless], backing: .buffered, defer: false)
        w.contentView = web
        w.orderFrontRegardless()
        web.load(URLRequest(url: URL(string: job.url)!))
        try? await Task.sleep(for: .seconds(job.wait ?? 8))
        for step in job.steps {
            if let js = step.js {
                do {
                    let result = try await web.evaluateJavaScript(js)
                    if let result { print("grab: js →", String(describing: result).prefix(600)) }
                } catch { print("grab: js error on", job.url, error.localizedDescription) }
            }
            if let s = step.wait { try? await Task.sleep(for: .seconds(s)) }
            if let path = step.shot {
                let snap = WKSnapshotConfiguration()
                // snapshotWidth is in points; asking for scale× the view width makes WebKit render that many points,
                // and the backing scale doubles it again on a Retina screen.
                snap.snapshotWidth = NSNumber(value: job.width * (job.scale ?? 4) / (w.backingScaleFactor))
                if let image = try? await web.takeSnapshot(configuration: snap), let tiff = image.tiffRepresentation,
                   let rep = NSBitmapImageRep(data: tiff), let png = rep.representation(using: .png, properties: [:]) {
                    try? png.write(to: URL(fileURLWithPath: path))
                    print("grab:", path, rep.pixelsWide, "×", rep.pixelsHigh, "←", web.url?.absoluteString ?? "")
                } else {
                    print("grab: snapshot failed for", path)
                }
            }
        }
        w.orderOut(nil)
    }
}
