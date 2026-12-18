import Foundation
import Observation

/// Which browser the site is told it's talking to. Google refuses sign-in from browsers it
/// doesn't recognise, so both options present as Safari.
enum Identity: String, Codable, CaseIterable, Identifiable {
    case safari, iphone
    var id: String { rawValue }
    var label: String { self == .safari ? "Mac" : "iPhone" }
    var userAgent: String {
        switch self {
        case .safari: "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Safari/605.1.15"
        case .iphone: "Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Mobile/15E148 Safari/604.1"
        }
    }
}

/// CSS selectors for a site's own play/next/previous buttons. Optional: without them, media
/// keys go through the page's Media Session handlers or the <video>/<audio> element.
struct Controls: Codable, Hashable {
    var play: String?
    var next: String?
    var prev: String?
}

struct Site: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var url: String
    var icon: String
    var width: Double = 380
    var height: Double = 600
    var zoom: Double = 0.85
    var identity: Identity = .safari
    var media: Bool = false
    var controls: Controls? = nil

    var host: String { URL(string: url)?.host ?? url }

    /// A copy with a fresh id, so each added template gets its own data store.
    func fresh() -> Site { var s = self; s.id = UUID(); return s }
}

func normalizedURL(_ text: String) -> String {
    let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
    if t.isEmpty || t.contains("://") { return t }
    return "https://" + t
}

/// What makes two addresses the same site: scheme, "www.", case and a trailing slash don't count.
func siteKey(_ url: String) -> String {
    var s = normalizedURL(url).lowercased()
    if let r = s.range(of: "://") { s = String(s[r.upperBound...]) }
    if s.hasPrefix("www.") { s.removeFirst(4) }
    while s.hasSuffix("/") { s.removeLast() }
    return s
}

/// A site for an address the user typed, named after its domain ("app.linear.app" → "Linear").
func customSite(_ text: String) -> Site? {
    let url = normalizedURL(text)
    guard let host = URL(string: url)?.host?.lowercased(), host.contains(".") else { return nil }
    let labels = host.split(separator: ".")
    let domain = labels[labels.count - 2]
    let name = domain.prefix(1).uppercased() + domain.dropFirst()
    return Site(name: name, url: url, icon: "globe")
}

let templates: [Site] = [
    Site(name: "YouTube Music", url: "https://music.youtube.com", icon: "ring", width: 340, height: 540, zoom: 0.8,
         media: true, controls: Controls(play: "#play-pause-button", next: ".next-button", prev: ".previous-button")),
    Site(name: "YouTube", url: "https://www.youtube.com", icon: "play.rectangle", width: 400, height: 600, zoom: 0.8, media: true),
    Site(name: "SoundCloud", url: "https://soundcloud.com", icon: "waveform", width: 400, height: 600, zoom: 0.8, media: true),
    Site(name: "ChatGPT", url: "https://chatgpt.com", icon: "bubble.left", width: 420, height: 640, zoom: 0.9),
    Site(name: "Claude", url: "https://claude.ai", icon: "sparkle", width: 420, height: 640, zoom: 0.9),
    Site(name: "Gemini", url: "https://gemini.google.com", icon: "sparkles", width: 420, height: 640, zoom: 0.9),
    Site(name: "WhatsApp", url: "https://web.whatsapp.com", icon: "phone.bubble", width: 480, height: 640, zoom: 0.8),
    Site(name: "Gmail", url: "https://mail.google.com", icon: "envelope", width: 400, height: 640, zoom: 0.9, identity: .iphone),
    Site(name: "Google Calendar", url: "https://calendar.google.com", icon: "calendar", width: 440, height: 600, zoom: 0.85),
    Site(name: "Google Keep", url: "https://keep.google.com", icon: "lightbulb", width: 380, height: 600, zoom: 0.85),
    Site(name: "Notion", url: "https://www.notion.so", icon: "doc.text", width: 440, height: 640, zoom: 0.85),
    Site(name: "Google Translate", url: "https://translate.google.com", icon: "character.bubble", width: 400, height: 560, zoom: 0.85, identity: .iphone),
]

/// The user's sites, saved as JSON in Application Support.
@MainActor @Observable
final class SiteStore {
    var sites: [Site] = [] {
        didSet { save(); onChange?() }
    }
    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored let file: URL
    @ObservationIgnored private(set) var isFirstRun = false

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Bartab", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        file = dir.appendingPathComponent("sites.json")
        // Bartab used to be called Perch: bring its site list across once. Sign-ins don't carry
        // over, because the new bundle id gets its own web storage.
        let old = dir.deletingLastPathComponent().appendingPathComponent("Perch/sites.json")
        if !FileManager.default.fileExists(atPath: file.path), FileManager.default.fileExists(atPath: old.path) {
            try? FileManager.default.copyItem(at: old, to: file)
        }
        if let data = try? Data(contentsOf: file), let saved = try? JSONDecoder().decode([Site].self, from: data) {
            sites = saved
        } else {
            isFirstRun = true
        }
    }

    private func save() {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        try? enc.encode(sites).write(to: file, options: .atomic)
    }

    func index(of id: UUID) -> Int? { sites.firstIndex { $0.id == id } }

    /// The site already added for this address, if any.
    func existing(_ url: String) -> Site? {
        let key = siteKey(url)
        return key.isEmpty ? nil : sites.first { siteKey($0.url) == key }
    }
}
