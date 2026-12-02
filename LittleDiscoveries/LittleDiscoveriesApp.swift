import SwiftUI

struct Demo: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var products: [String]
    var topics: [String]
    var invitation: String
    var setup: [String]
    var steps: [String]
    var sources: [String]
    var status: String
    var kind: String? = nil
}
struct Fact: Codable { var text: String; var demoID: String }
struct Catalog: Codable { var demos: [Demo]; var facts: [Fact] }
struct Visit: Codable, Identifiable { var id = UUID(); var demoID: String; var date = Date() }
struct SavedState: Codable {
    var custom: [Demo] = []
    var favorites: Set<String> = []
    var progress: [String: Set<Int>] = [:]
    var visits: [Visit] = []
}
@MainActor final class DemoStore: ObservableObject {
    @Published var state: SavedState { didSet { save() } }
    @Published var error: String?
    let catalog: Catalog
    private static let key = "LittleDiscoveries.state.v1"
    init() {
        do {
            guard let url = Bundle.main.url(forResource: "catalog", withExtension: "json") else { throw CocoaError(.fileNoSuchFile) }
            catalog = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: url))
        } catch { catalog = Catalog(demos: [], facts: []) }
        if let data = UserDefaults.standard.data(forKey: Self.key), let saved = try? JSONDecoder().decode(SavedState.self, from: data) { state = saved }
        else { state = SavedState() }
        if catalog.demos.isEmpty { error = "The bundled catalog could not be loaded." }
    }
    var demos: [Demo] { catalog.demos + state.custom }
    var products: [String] { Array(Set(demos.flatMap(\.products))).sorted() }
    func save() {
        do { UserDefaults.standard.set(try JSONEncoder().encode(state), forKey: Self.key) }
        catch { self.error = "Your changes could not be saved." }
    }
    func favorite(_ id: String) {
        if state.favorites.contains(id) { state.favorites.remove(id) } else { state.favorites.insert(id) }
    }
    func toggle(_ id: String, _ step: Int) {
        var checked = state.progress[id, default: []]
        if checked.contains(step) { checked.remove(step) } else { checked.insert(step) }
        state.progress[id] = checked
    }
    func finish(_ id: String) { state.visits.insert(Visit(demoID: id), at: 0); state.progress[id] = nil }
    func put(_ demo: Demo) {
        if let index = state.custom.firstIndex(where: { $0.id == demo.id }) { state.custom[index] = demo }
        else { state.custom.append(demo) }
    }
}

@main struct LittleDiscoveriesApp: App {
    @StateObject private var store = DemoStore()
    var body: some Scene { WindowGroup { RootView().environmentObject(store).tint(.tomato) } }
}
extension Color { static let tomato = Color(red: 0.76, green: 0.25, blue: 0.19) }
struct RootView: View {
    @EnvironmentObject var store: DemoStore
    var body: some View {
        TabView {
            HomeView().tabItem { Label("Discover", systemImage: "sparkles") }
            DemoLibrary().tabItem { Label("Demos", systemImage: "square.grid.2x2") }
            SavedView().tabItem { Label("Saved", systemImage: "star") }
            StudioView().tabItem { Label("Create", systemImage: "wand.and.stars") }
        }
        .alert("Something needs attention", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) { Button("OK") { store.error = nil } } message: { Text(store.error ?? "") }
    }
}
struct HomeView: View {
    @EnvironmentObject var store: DemoStore
    @State private var picker = false
    @State private var active: Demo?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var float = false
    var daily: Fact? {
        guard !store.catalog.facts.isEmpty else { return nil }
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        return store.catalog.facts[day % store.catalog.facts.count]
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    Text("A little discovery.\nA meaningful connection.").font(.largeTitle.bold()).multilineTextAlignment(.center)
                    HStack { Text("create").font(.title); Spacer(); Text("explore").font(.headline) }.foregroundStyle(.secondary)
                    Button {
                        if let id = daily?.demoID { active = store.demos.first { $0.id == id } }
                    } label: {
                        VStack(alignment: .leading, spacing: 16) {
                            Label("TODAY’S LITTLE DISCOVERY", systemImage: "sparkle").font(.caption.bold())
                            Text(daily?.text ?? "Find something worth sharing.").font(.title2.weight(.medium))
                            Text("Explore this demo →").font(.subheadline.bold())
                        }.padding(28).frame(maxWidth: .infinity, alignment: .leading)
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 30))
                            .shadow(color: .blue.opacity(0.12), radius: 24, y: 12)
                            .rotationEffect(.degrees(reduceMotion ? 0 : (float ? 1 : -1)))
                            .offset(y: reduceMotion ? 0 : (float ? -4 : 4))
                    }.buttonStyle(.plain)
                    HStack { Text("connect").font(.headline); Spacer(); Text("imagine").font(.title2); Text("play").font(.caption) }.foregroundStyle(.secondary)
                    Button("Find a demo", systemImage: "magnifyingglass") { picker = true }.buttonStyle(.borderedProminent).controlSize(.large)
                    Text("Personal practice companion").font(.caption).foregroundStyle(.secondary)
                }.padding(24)
            }
            .background(LinearGradient(colors: [Color.blue.opacity(0.15), Color(.systemBackground), Color.red.opacity(0.06)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .navigationTitle("Little Discoveries").navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $picker) { ProductPicker() }
            .sheet(item: $active) { DemoSession(demo: $0) }
            .onAppear { if !reduceMotion { withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) { float = true } } }
        }
    }
}
struct ProductPicker: View {
    @EnvironmentObject var store: DemoStore
    @State private var selected = "iPhone"
    let families = ["iPhone", "iPad", "Watch", "MacBook", "HomePod"]
    var body: some View {
        NavigationStack {
            VStack {
                Text("What are we exploring?").font(.title2.bold()).padding()
                Picker("Product dial", selection: $selected) { ForEach(families, id: \.self) { Text($0).tag($0) } }.pickerStyle(.wheel).frame(height: 150)
                List(store.products.filter { $0.contains(selected) }, id: \.self) { product in
                    NavigationLink(product) { TopicView(product: product) }
                }
                NavigationLink("Search all demos") { DemoLibrary(embedded: true) }.padding()
            }.navigationTitle("Choose a product").navigationBarTitleDisplayMode(.inline)
        }
    }
}
struct TopicView: View {
    @EnvironmentObject var store: DemoStore
    let product: String
    var topics: [String] { Array(Set(store.demos.filter { $0.products.contains(product) }.flatMap(\.topics))).sorted() }
    var body: some View { List(topics, id: \.self) { topic in NavigationLink(topic.capitalized) { DemoLibrary(product: product, topic: topic, embedded: true) } }.navigationTitle(product) }
}
struct DemoLibrary: View {
    @EnvironmentObject var store: DemoStore
    var product: String? = nil
    var topic: String? = nil
    var embedded = false
    @State private var query = ""
    @State private var active: Demo?
    var matches: [Demo] {
        store.demos.filter { d in
            (product == nil || d.products.contains(product!)) && (topic == nil || d.topics.contains(topic!)) &&
            (query.isEmpty || ([d.title] + d.products + d.topics).joined(separator: " ").localizedCaseInsensitiveContains(query))
        }
    }
    var content: some View {
        List {
            if matches.isEmpty { ContentUnavailableView.search(text: query) }
            ForEach(matches) { d in Button { active = d } label: { DemoRow(demo: d) }.buttonStyle(.plain) }
        }.navigationTitle(topic?.capitalized ?? "Demo library")
            .searchable(text: $query, prompt: "Product, interest, or feature")
            .sheet(item: $active) { DemoSession(demo: $0) }
    }
    var body: some View { if embedded { content } else { NavigationStack { content } } }
}
struct DemoRow: View {
    let demo: Demo
    var body: some View {
        VStack(alignment: .leading, spacing: 6) { Text(demo.title).font(.headline); Text(demo.products.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary); Text([demo.kind, demo.status].compactMap { $0 }.joined(separator: " · ")).font(.caption2).foregroundStyle(Color.tomato) }.padding(.vertical, 6)
    }
}
struct DemoSession: View {
    @EnvironmentObject var store: DemoStore
    @Environment(\.dismiss) var dismiss
    let demo: Demo
    @State private var started = false
    var body: some View {
        NavigationStack {
            List {
                Section { Text(demo.invitation).font(.title3); Text([demo.kind, demo.status].compactMap { $0 }.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary) }
                if !started {
                    Section("Four discovery prompts") {
                        Text("What would you like to do with \(demo.topics.first ?? "this feature")?")
                        Text("How do you do that today?")
                        Text("What would make that easier or more enjoyable?")
                        Text("Would you like to try this together?")
                    }
                    Section("Before you begin") { ForEach(demo.setup, id: \.self) { Text($0) } }
                    Section("What to expect") { Text("\(demo.steps.count) steps. Move freely through the walkthrough; check off each step as you practice.") }
                    Button(store.state.progress[demo.id, default: []].isEmpty ? "Start demo" : "Resume demo") { started = true }.font(.headline)
                } else {
                    Section("Walkthrough · progress saves automatically") {
                        ForEach(Array(demo.steps.enumerated()), id: \.offset) { index, step in
                            Button { store.toggle(demo.id, index) } label: {
                                HStack(alignment: .top, spacing: 12) {
                                    Image(systemName: store.state.progress[demo.id, default: []].contains(index) ? "checkmark.circle.fill" : "circle").foregroundStyle(Color.tomato)
                                    VStack(alignment: .leading, spacing: 8) { Text("STEP \(index + 1)").font(.caption.bold()); Text(step).foregroundStyle(.primary) }
                                }.padding(.vertical, 10)
                            }.buttonStyle(.plain)
                        }
                    }
                    Section("Make the connection") { Text("Where would this be useful for you?"); Text("Restore settings and remove only the sample content you created.") }
                    Button("End demo & save practice") { store.finish(demo.id); dismiss() }.font(.headline)
                }
                Section("Sources") {
                    ForEach(demo.sources, id: \.self) { source in if let url = URL(string: source), ["https", "http"].contains(url.scheme ?? "") { Link(destination: url) { Text(url.host ?? "Source").lineLimit(1) } } }
                }
            }.navigationTitle(demo.title).navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { Button("Close") { dismiss() } }
                    ToolbarItem(placement: .topBarTrailing) { Button { store.favorite(demo.id) } label: { Image(systemName: store.state.favorites.contains(demo.id) ? "star.fill" : "star") }.accessibilityLabel("Toggle favorite") }
                }
        }
    }
}
struct SavedView: View {
    @EnvironmentObject var store: DemoStore
    @State private var active: Demo?
    var body: some View {
        NavigationStack {
            List {
                Section("Favorites") {
                    if store.state.favorites.isEmpty { Text("Star a demo to keep it here.").foregroundStyle(.secondary) }
                    ForEach(store.demos.filter { store.state.favorites.contains($0.id) }) { d in Button { active = d } label: { DemoRow(demo: d) } }
                }
                Section("Practice history") {
                    if store.state.visits.isEmpty { Text("Completed sessions will appear here.").foregroundStyle(.secondary) }
                    ForEach(store.state.visits) { visit in
                        if let d = store.demos.first(where: { $0.id == visit.demoID }) {
                            Button { active = d } label: { VStack(alignment: .leading) { Text(d.title); Text(visit.date, style: .date).font(.caption).foregroundStyle(.secondary) } }
                        }
                    }
                }
            }.navigationTitle("Your discoveries").sheet(item: $active) { DemoSession(demo: $0) }
        }
    }
}
struct StudioView: View {
    @EnvironmentObject var store: DemoStore
    @State private var editor = false
    @State private var editing: Demo?
    let chapters: [(String, Int)] = [("Visited Places",30),("Offline Maps",198),("Adding Stops",408),("Sharing ETA",518),("Private Notes",560),("Custom Walking Routes",631),("Look Around",752),("Local Guides",783)]
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button("Create your own demo", systemImage: "plus.circle") { editor = true }
                    Text("Combine steps from your library, then edit them into a story for your customer.").font(.subheadline).foregroundStyle(.secondary)
                }
                Section("Your editable demos") {
                    ForEach(store.state.custom) { d in Button(d.title) { editing = d } }
                }
                Section("First video source · awaiting transcript") {
                    Text("8 Hidden Apple Maps Tricks Most iPhone Users Never Find").font(.headline)
                    Text("Proper Honest Tech · Chapter titles and times read from the video description. Video instructions have not been transcribed or verified.").font(.caption).foregroundStyle(.secondary)
                    ForEach(chapters, id: \.1) { chapter in
                        Link(destination: URL(string: "https://www.youtube.com/watch?v=0hi0aKYR6R8&t=\(chapter.1)s")!) { Label(chapter.0, systemImage: "play.circle") }
                    }
                }
                Section("Video importer") { Text("Automatic transcription and visual extraction are planned. This version saves manually authored guides locally; it does not send videos or customer information to an AI service.").font(.subheadline) }
            }.navigationTitle("Demo studio")
                .sheet(isPresented: $editor) { DemoEditor() }
                .sheet(item: $editing) { DemoEditor(existing: $0) }
        }
    }
}
struct DemoEditor: View {
    @EnvironmentObject var store: DemoStore
    @Environment(\.dismiss) var dismiss
    var existing: Demo? = nil
    @State private var title = ""
    @State private var product = "iPhone"
    @State private var topic = "travel"
    @State private var invitation = ""
    @State private var setup = ""
    @State private var steps = ""
    @State private var source = ""
    @State private var combine = false
    @State private var assistant = false
    func lines(_ text: String) -> [String] { text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty } }
    var valid: Bool { !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !lines(steps).isEmpty && !lines(product).isEmpty }
    var body: some View {
        NavigationStack {
            Form {
                Section("The story") {
                    TextField("Demo title", text: $title)
                    TextField("Product", text: $product)
                    TextField("Purpose or topic", text: $topic)
                    TextField("Customer invitation", text: $invitation, axis: .vertical)
                }
                Section("Setup · one requirement per line") { TextEditor(text: $setup).frame(minHeight: 80) }
                Section("Walkthrough · one step per line") {
                    Button("Find related demos", systemImage: "sparkles") { assistant = true }
                    Button("Add steps from another demo") { combine = true }
                    TextEditor(text: $steps).frame(minHeight: 220)
                }
                Section("Source links · one per line") { TextEditor(text: $source).frame(minHeight: 80).textInputAutocapitalization(.never).autocorrectionDisabled() }
                Section { Text("Saved as a draft until you rehearse it. Edit, reorder, or remove lines before saving.").font(.caption) }
            }.navigationTitle(existing == nil ? "Create a demo" : "Edit your demo")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Save") {
                        store.put(Demo(id: existing?.id ?? UUID().uuidString, title: title.trimmingCharacters(in: .whitespacesAndNewlines), products: lines(product), topics: lines(topic), invitation: invitation, setup: lines(setup), steps: lines(steps), sources: lines(source), status: "Personal draft · rehearse before use")); dismiss()
                    }.disabled(!valid) }
                }
                .onAppear { if let d = existing { title = d.title; product = d.products.joined(separator: "\n"); topic = d.topics.joined(separator: "\n"); invitation = d.invitation; setup = d.setup.joined(separator: "\n"); steps = d.steps.joined(separator: "\n"); source = d.sources.joined(separator: "\n") } }
                .sheet(isPresented: $assistant) {
                    DemoAssistant(demos: store.demos.filter { $0.id != existing?.id }) { selected in
                        steps = (lines(steps) + selected.map { step in
                            step.requiresVerification ? "[Needs verification] " + step.text : step.text
                        }).joined(separator: "\n")
                        setup = (lines(setup) + selected.flatMap { $0.demo?.setup ?? [] }).uniqued().joined(separator: "\n")
                        source = (lines(source) + selected.flatMap { $0.demo?.sources ?? [] }).uniqued().joined(separator: "\n")
                    }
                }
                .sheet(isPresented: $combine) {
                    NavigationStack { List(store.demos) { d in Button(d.title) {
                        steps = (lines(steps) + d.steps).joined(separator: "\n")
                        setup = Array(Set(lines(setup) + d.setup)).sorted().joined(separator: "\n")
                        source = Array(Set(lines(source) + d.sources)).sorted().joined(separator: "\n")
                        combine = false
                    } }.navigationTitle("Choose steps").toolbar { Button("Cancel") { combine = false } } }
                }
        }
    }
}
