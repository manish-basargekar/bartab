import AppKit

/// Icons offered in Settings. "ring" is drawn here (a ring with a play triangle); the rest are SF Symbols.
let iconChoices: [String] = [
    "ring", "play.rectangle", "play.circle", "music.note", "headphones", "waveform", "radio", "mic",
    "bubble.left", "sparkle", "sparkles", "brain", "phone.bubble", "envelope", "calendar", "lightbulb",
    "doc.text", "note.text", "checklist", "list.bullet", "book", "newspaper", "character.bubble", "globe",
    "chart.bar", "cart", "map", "camera", "person.2", "terminal", "bolt", "star", "leaf", "tray", "square.grid.2x2", "link",
].filter { $0 == "ring" || NSImage(systemSymbolName: $0, accessibilityDescription: nil) != nil }

private func ringIcon(filled: Bool) -> NSImage {
    NSImage(size: NSSize(width: 18, height: 18), flipped: false) { r in
        NSColor.black.set()
        if filled {
            NSBezierPath(ovalIn: r.insetBy(dx: 1, dy: 1)).fill()
        } else {
            let ring = NSBezierPath(ovalIn: r.insetBy(dx: 1.75, dy: 1.75))
            ring.lineWidth = 1.5
            ring.stroke()
        }
        let tri = NSBezierPath()
        tri.move(to: NSPoint(x: 7.2, y: 5.6))
        tri.line(to: NSPoint(x: 12.6, y: 9))
        tri.line(to: NSPoint(x: 7.2, y: 12.4))
        tri.close()
        tri.lineJoinStyle = .round
        tri.lineWidth = 1
        if filled { NSGraphicsContext.current?.compositingOperation = .destinationOut }
        tri.fill()
        tri.stroke()
        return true
    }
}

/// The menu bar image for an icon name. While media plays, it switches to the filled variant when there is one.
func barIcon(_ name: String, playing: Bool = false) -> NSImage {
    let img: NSImage
    if name == "ring" {
        img = ringIcon(filled: playing)
    } else {
        let cfg = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)
        let symbol = (playing ? NSImage(systemSymbolName: name + ".fill", accessibilityDescription: nil) : nil)
            ?? NSImage(systemSymbolName: name, accessibilityDescription: nil)
            ?? NSImage(systemSymbolName: "globe", accessibilityDescription: nil)!
        img = symbol.withSymbolConfiguration(cfg) ?? symbol
    }
    img.isTemplate = true
    return img
}
