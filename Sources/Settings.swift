import SwiftUI

struct SettingsView: View {
    @Bindable var store: SiteStore
    @State var selection: UUID?

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                ForEach(store.sites) { site in
                    Label {
                        Text(site.name)
                    } icon: {
                        Image(nsImage: barIcon(site.icon)).renderingMode(.template)
                    }
                    .tag(site.id)
                }
            }
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 2) {
                    Menu {
                        ForEach(templates) { t in Button(t.name) { add(t) } }
                        Divider()
                        Button("Custom site…") { add(Site(name: "New site", url: "", icon: "globe")) }
                    } label: {
                        Image(systemName: "plus").frame(width: 22, height: 22)
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .fixedSize()
                    .help("Add a site")
                    Button {
                        removeSelected()
                    } label: {
                        Image(systemName: "minus").frame(width: 22, height: 22)
                    }
                    .buttonStyle(.borderless)
                    .disabled(selection == nil)
                    .help("Remove the selected site")
                    Spacer()
                    Button("Templates") { selection = nil }
                        .buttonStyle(.borderless)
                        .font(.callout)
                }
                .padding(8)
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 210)
        } detail: {
            if let id = selection, let binding = binding(for: id) {
                SiteForm(site: binding).id(id)
            } else {
                Gallery(store: store, add: add)
            }
        }
        .tint(.bartab)
    }

    /// Adds a template, or selects it if that address is already added. A blank custom site is always new,
    /// which is how you add the same site twice for two accounts.
    private func add(_ template: Site) {
        if let same = store.existing(template.url) { selection = same.id; return }
        let site = template.fresh()
        store.sites.append(site)
        selection = site.id
    }

    private func removeSelected() {
        guard let id = selection else { return }
        selection = nil
        store.sites.removeAll { $0.id == id }
    }

    /// A binding that looks the site up by id, so removing a site can't leave a stale index behind.
    private func binding(for id: UUID) -> Binding<Site>? {
        guard let current = store.sites.first(where: { $0.id == id }) else { return nil }
        return Binding(
            get: { store.sites.first { $0.id == id } ?? current },
            set: { new in if let i = store.index(of: id) { store.sites[i] = new } }
        )
    }
}

/// Shown when no site is selected: the templates, one click each.
struct Gallery: View {
    var store: SiteStore
    var add: (Site) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Put a website in your menu bar").font(.title2.weight(.semibold))
                    Text("Each one gets its own icon, its own window size and its own sign-in. Left click opens it, right click shows its menu.")
                        .foregroundStyle(.secondary)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 10)], spacing: 10) {
                    ForEach(templates) { t in
                        card(t, added: store.existing(t.url) != nil)
                    }
                    card(Site(name: "Any website", url: "", icon: "globe"), added: false)
                }
            }
            .padding(24)
        }
    }

    private func card(_ t: Site, added: Bool) -> some View {
        Button {
            add(t)
        } label: {
            HStack(spacing: 10) {
                Image(nsImage: barIcon(t.icon)).renderingMode(.template)
                    .frame(width: 30, height: 30)
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 7))
                VStack(alignment: .leading, spacing: 1) {
                    Text(t.name).fontWeight(.medium).lineLimit(1)
                    Text(t.url.isEmpty ? "Type an address" : t.host).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
                if added { Image(systemName: "checkmark").foregroundStyle(.secondary).help("Already added; click to add another") }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct SiteForm: View {
    @Binding var site: Site
    @State private var address = ""

    var body: some View {
        Form {
            Section {
                TextField("Name", text: $site.name)
                HStack {
                    TextField("Address", text: $address, prompt: Text("example.com"))
                        .onSubmit(load)
                    if normalizedURL(address) != site.url {
                        Button("Load", action: load)
                    }
                }
            }
            Section("Menu bar icon") {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(30), spacing: 6), count: 12), alignment: .leading, spacing: 6) {
                    ForEach(iconChoices, id: \.self) { name in
                        Button {
                            site.icon = name
                        } label: {
                            Image(nsImage: barIcon(name)).renderingMode(.template)
                                .frame(width: 30, height: 30)
                                .background(site.icon == name ? Color.bartab.opacity(0.25) : .clear,
                                            in: RoundedRectangle(cornerRadius: 6))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help(name == "ring" ? "Ring" : name)
                    }
                }
                .padding(.vertical, 4)
            }
            Section("Window") {
                LabeledContent("Width") {
                    HStack { Slider(value: $site.width, in: 280...900, step: 10); Text("\(Int(site.width))").monospacedDigit().frame(width: 36, alignment: .trailing) }
                }
                LabeledContent("Height") {
                    HStack { Slider(value: $site.height, in: 320...1000, step: 10); Text("\(Int(site.height))").monospacedDigit().frame(width: 36, alignment: .trailing) }
                }
                LabeledContent("Zoom") {
                    HStack { Slider(value: $site.zoom, in: 0.5...1.5, step: 0.05); Text("\(Int((site.zoom * 100).rounded()))%").monospacedDigit().frame(width: 36, alignment: .trailing) }
                }
                Picker("Show the site's version for", selection: $site.identity) {
                    ForEach(Identity.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
            }
            Section {
                Toggle(isOn: $site.media) {
                    Text("Media controls")
                    Text("Play/pause and skip keys control this site, the song shows in Control Center, and the icon fills in while it plays.")
                }
            }
        }
        .formStyle(.grouped)
        .onAppear { address = site.url }
    }

    private func load() {
        site.url = normalizedURL(address)
        address = site.url
        if site.name == "New site", let host = URL(string: site.url)?.host {
            site.name = host.replacingOccurrences(of: "www.", with: "")
        }
    }
}
