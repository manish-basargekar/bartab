import SwiftUI
import ServiceManagement

extension Color {
    /// Aqua blue, #1660D0 (early Mac OS X): Bartab's accent everywhere, same as the site.
    static let bartab = Color(.sRGB, red: 22 / 255, green: 96 / 255, blue: 208 / 255)
}

/// First-run welcome: what Bartab is, pick sites, how to use it. `finish` gets the chosen templates.
struct Onboarding: View {
    var finish: ([Site]) -> Void
    var startStep = 0   // `--onboarding <step>` opens at a step, for screenshots
    @State private var step = 0
    @State private var picked: Set<String> = ["YouTube Music"]
    @State private var atLogin = SMAppService.mainApp.status == .enabled
    @State private var custom = ""
    @FocusState private var customFocused: Bool

    /// The typed address as a site, unless it's empty, not an address, or one of the templates.
    private var customPick: Site? {
        guard let site = customSite(custom) else { return nil }
        return templates.contains { siteKey($0.url) == siteKey(site.url) } ? nil : site
    }
    /// A typed address that matches a template ticks that template instead.
    private var customTemplate: Site? {
        guard let site = customSite(custom) else { return nil }
        return templates.first { siteKey($0.url) == siteKey(site.url) }
    }
    private var chosen: [Site] {
        var list = templates.filter { picked.contains($0.name) }
        if let t = customTemplate, !picked.contains(t.name) { list.append(t) }
        if let c = customPick { list.append(c) }
        return list
    }

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch step {
                case 0: welcome
                case 1: pick
                default: howTo
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 40)
            .padding(.top, 36)

            Divider()
            HStack {
                HStack(spacing: 6) {
                    ForEach(0..<3) { i in
                        Circle().fill(i == step ? Color.primary : Color.primary.opacity(0.2)).frame(width: 6, height: 6)
                    }
                }
                Spacer()
                if step > 0 { Button("Back") { step -= 1 } }
                Button(primaryTitle) { next() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
                    .disabled(step == 1 && chosen.isEmpty)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .frame(width: 600, height: 540)
        .tint(.bartab)
        .onAppear { step = startStep }
    }

    private var primaryTitle: String {
        switch step {
        case 0: "Get Started"
        case 1: chosen.count == 1 ? "Add 1 Site" : "Add \(chosen.count) Sites"
        default: "Done"
        }
    }

    private func next() {
        if step < 2 { step += 1; return }
        finish(chosen)
    }

    // MARK: steps

    private var welcome: some View {
        VStack(spacing: 18) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 112, height: 112)
            VStack(spacing: 6) {
                Text("Welcome to Bartab").font(.largeTitle.weight(.semibold))
                Text("Put any website in your menu bar, one click away.")
                    .font(.title3).foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 14) {
                point("menubar.rectangle", "Its own icon", "Each site sits in the menu bar and opens as a small panel under its icon.")
                point("person.crop.circle", "Its own sign-in", "Sites don't share cookies, so you can add the same site twice for two accounts.")
                point("music.note", "Keeps playing", "Close the panel and music keeps going. Play/pause and skip keys work too.")
            }
            .padding(.top, 10)
            .frame(maxWidth: 420)
            Spacer(minLength: 0)
        }
    }

    private var pick: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Pick your sites").font(.title.weight(.semibold))
                Text("Tick a few, or type any address below. You can add more later in Settings.").foregroundStyle(.secondary)
            }
            ScrollView {
                VStack(spacing: 8) {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(templates) { t in
                        let on = picked.contains(t.name)
                        Button {
                            if on { picked.remove(t.name) } else { picked.insert(t.name) }
                        } label: {
                            HStack(spacing: 10) {
                                Image(nsImage: barIcon(t.icon)).renderingMode(.template).frame(width: 24, height: 24)
                                Text(t.name).lineLimit(1)
                                Spacer(minLength: 0)
                                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(on ? Color.bartab : Color.secondary.opacity(0.5))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 9)
                            .background(on ? Color.bartab.opacity(0.12) : Color.primary.opacity(0.05),
                                        in: RoundedRectangle(cornerRadius: 9))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                customField
                }
            }
        }
    }

    private var customField: some View {
        let note: String? = custom.trimmingCharacters(in: .whitespaces).isEmpty ? nil
            : customTemplate.map { "That's \($0.name), already in the list." }
            ?? (customPick == nil ? "Type a full address, like linear.app" : nil)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Image(systemName: "globe").frame(width: 24, height: 24)
                    .foregroundStyle(customPick != nil ? Color.bartab : Color.primary)
                TextField("Any other site, like linear.app", text: $custom)
                    .textFieldStyle(.plain)
                    .focused($customFocused)
                    .onSubmit { if !chosen.isEmpty { next() } }
                if customPick != nil {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.bartab)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(customPick != nil ? Color.bartab.opacity(0.12) : Color.primary.opacity(0.05),
                        in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9)
                .strokeBorder(customFocused ? Color.bartab.opacity(0.6) : .clear, lineWidth: 1))
            Text(note ?? " ").font(.callout).foregroundStyle(.secondary)
        }
    }

    private var howTo: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("How to use it").font(.title.weight(.semibold))
            VStack(alignment: .leading, spacing: 14) {
                row(keys: ["Click"], "Open or close a site's panel.")
                row(keys: ["Right-click"], "Its menu: play/pause, reload, open in browser, edit, settings.")
                row(keys: ["⌘", "−"], "Zoom the open panel out. ⌘ = zooms in, ⌘ 0 resets.")
                row(keys: ["⌘", "drag"], "Move menu bar icons. If one is hidden behind the notch, drag it right.")
            }
            Divider()
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Open Bartab at login")
                    Text("So your sites are in the menu bar every time you start your Mac.")
                        .font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("Open Bartab at login", isOn: $atLogin).labelsHidden()
            }
            .toggleStyle(.switch)
            .onChange(of: atLogin) { _, on in
                do { if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } }
                catch { atLogin = SMAppService.mainApp.status == .enabled }
            }
            Text("Open Settings again by right-clicking any icon, or by opening Bartab from Applications.")
                .font(.callout).foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
    }

    // MARK: pieces

    private func point(_ symbol: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol).font(.title2).frame(width: 30).foregroundStyle(Color.bartab)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.semibold)
                Text(text).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func row(keys: [String], _ text: String) -> some View {
        HStack(spacing: 14) {
            HStack(spacing: 4) {
                ForEach(keys, id: \.self) { k in
                    Text(k).font(.callout.weight(.medium))
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 5))
                        .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Color.primary.opacity(0.15)))
                }
            }
            .frame(width: 110, alignment: .leading)
            Text(text)
        }
    }
}
