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
    var keywords: [String]? = nil
    var scope: String? = nil
    var isCompound: Bool { scope == "compound" || kind == "compound" }
}
struct Fact: Codable { var text: String; var demoID: String }
struct Catalog: Codable { var demos: [Demo]; var facts: [Fact] }
struct Visit: Codable, Identifiable { var id = UUID(); var demoID: String; var date = Date() }
struct SavedState: Codable {
    var custom: [Demo] = []
    var favorites: Set<String> = []
    var progress: [String: Set<Int>] = [:]
    var visits: [Visit] = []
    var catalogRevision: Int? = nil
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
        // Rewritten camera steps must not inherit checkmarks from the old instructions.
        if state.catalogRevision != 2 {
            state.progress["D01"] = nil; state.progress["D02"] = nil
            state.catalogRevision = 2
        }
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
        HomeView()
        .task {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("--ai-smoke-test") {
                await AISmokeTest.run(demos: store.catalog.demos)
            }
            #endif
        }
        .alert("Something needs attention", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) { Button("OK") { store.error = nil } } message: { Text(store.error ?? "") }
    }
}
struct HomeView: View {
    @State private var create = false
    @State private var saved = false
    @State private var studio = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var float = false
    private let reminders = [
        "Welcome warmly. A little curiosity can become a meaningful connection.",
        "Ask permission, then listen. The best demo starts with what matters to them.",
        "Invite them to pick up a phone and try it with you. Let discovery be theirs.",
        "Make it personal. Connect the feature to something they want to do.",
        "Check what you heard. Their next question may reveal a better solution."
    ]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    Text("Find your next\nlittle discovery.")
                        .font(.largeTitle.bold()).multilineTextAlignment(.center)
                    VStack(alignment: .leading, spacing: 14) {
                        Label("A LITTLE REMINDER", systemImage: "sparkle").font(.caption.bold())
                        Text(reminders[(Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0) % reminders.count])
                            .font(.title2.weight(.medium))
                    }
                    .padding(26).frame(maxWidth: .infinity, alignment: .leading)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 30))
                    .shadow(color: .blue.opacity(0.12), radius: 24, y: 12)
                    .rotationEffect(.degrees(reduceMotion ? 0 : (float ? 1 : -1)))
                    .offset(y: reduceMotion ? 0 : (float ? -4 : 4))
                    VStack(spacing: 14) {
                        Button { create = true } label: {
                            EntryCard(title: "Create your own demo", detail: "Build a walkthrough together.", symbol: "wand.and.stars")
                        }
                        NavigationLink { QuestionView() } label: {
                            EntryCard(title: "Ask a question", detail: "Find a demo for their goal.", symbol: "bubble.left.and.bubble.right")
                        }
                    }.buttonStyle(.plain)
                }.padding(24)
            }
            .background(LinearGradient(colors: [Color.blue.opacity(0.15), Color(.systemBackground), Color.red.opacity(0.06)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .navigationTitle("Little Discoveries").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Your created demos", systemImage: "pencil") { studio = true }
                        Button("Saved & practice history", systemImage: "star") { saved = true }
                        NavigationLink("Browse all demos") { DemoLibrary(embedded: true) }
                    } label: { Image(systemName: "ellipsis.circle").accessibilityLabel("Library and saved demos") }
                }
            }
            .sheet(isPresented: $create) { DemoCreationFlow() }
            .sheet(isPresented: $saved) { SavedView() }
            .sheet(isPresented: $studio) { StudioView() }
            .onAppear { if !reduceMotion { withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) { float = true } } }
        }
    }
}
struct EntryCard: View {
    let title: String
    let detail: String
    let symbol: String
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: symbol).font(.title2).foregroundStyle(Color.tomato).frame(width: 30)
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.secondary)
        }.padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.tomato.opacity(0.18)))
            .contentShape(RoundedRectangle(cornerRadius: 22))
    }
}

// Local matching keeps questions on device; it never invents a walkthrough.
enum DemoMatcher {
    static func terms(_ text: String) -> Set<String> {
        let ignored: Set<String> = ["a", "an", "and", "are", "can", "customer", "demo", "do", "for", "how", "i", "in", "is", "it", "me", "my", "of", "on", "or", "show", "the", "their", "them", "they", "to", "use", "want", "wants", "with", "would", "work", "out", "up"]
        return Set(text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)).subtracting(ignored)
    }
    static func matches(_ question: String, demos: [Demo], family: String) -> [Demo] {
        let words = terms(question)
        return demos.compactMap { demo -> (Demo, Int)? in
            guard family == "Any product" || demo.products.contains(where: { $0.localizedCaseInsensitiveContains(family) }) else { return nil }
            let searchable = terms(([demo.title, demo.invitation] + demo.topics + demo.products + (demo.keywords ?? [])).joined(separator: " "))
            let score = words.intersection(searchable).count
            return score > 0 ? (demo, score) : nil
        }.sorted { $0.1 == $1.1 ? $0.0.title < $1.0.title : $0.1 > $1.1 }.map { $0.0 }
    }
}
struct DemoQuestion: Identifiable {
    let id: String
    let title: String
    let goal: String
    let demoID: String
    static let examples = [
        DemoQuestion(id: "photos", title: "Take better family photos", goal: "Help me catch the best moment in family photos", demoID: "live-photo-moment"),
        DemoQuestion(id: "travel", title: "Get ready for a trip", goal: "Prepare a map for a trip without reliable signal", demoID: "maps-offline"),
        DemoQuestion(id: "project", title: "Turn a photo into a plan", goal: "Turn a photo into a project checklist", demoID: "photo-to-note")
    ]
}
enum DemoRouting {
    static func demo(for question: DemoQuestion, in demos: [Demo]) -> Demo? {
        demos.first { $0.id == question.demoID }
    }
    static func matches(_ goal: String, demos: [Demo]) -> [Demo] {
        DemoMatcher.matches(goal, demos: demos, family: "iPhone")
    }
}
struct QuestionView: View {
    @EnvironmentObject var store: DemoStore
    @State private var question = ""
    @StateObject private var ai = OnDeviceAI()
    @State private var active: Demo?
    @State private var create = false
    @State private var searched = false
    @State private var followUp: AISolution?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("What would they like to do?").font(.title2.bold())
                ForEach(DemoQuestion.examples) { example in
                    ChoiceButton(example.title) {
                        ai.reset(); followUp = nil
                        active = DemoRouting.demo(for: example, in: store.demos)
                        if active == nil { question = example.goal; findDemo() }
                    }.accessibilityIdentifier("question-" + example.id)
                }
                VStack(alignment: .leading, spacing: 12) {
                    TextField("Or write your own goal", text: $question, axis: .vertical)
                        .textFieldStyle(.roundedBorder).lineLimit(1...3).accessibilityIdentifier("customer-goal")
                    Button("Find my demo", action: findDemo)
                        .buttonStyle(.borderedProminent).controlSize(.large)
                        .disabled(!AIContext.validGoal(question) || ai.busy)
                        .accessibilityIdentifier("find-demo")
                    if question.count > AIContext.goalLimit { Text("Keep your goal under 600 characters.").font(.caption) }
                }
                if ai.busy || ai.error != nil { AIStatusView(ai: ai) }
                if let followUp {
                    ChoiceQuestion(title: followUp.question, choices: followUp.answers) { answer in
                        let goal = String(question.prefix(400)) + ". " + String(answer.prefix(180))
                        self.followUp = nil
                        findDemo(goal: goal)
                    }
                }
                if searched && !ai.busy && active == nil {
                    ChoiceButton("Create a demo for this goal", symbol: "wand.and.stars") { create = true }
                    if !ai.available { Text("No catalog match yet. Create one or choose another goal.").font(.subheadline).foregroundStyle(.secondary) }
                }
                NavigationLink("Browse all demos") { DemoLibrary(embedded: true) }.font(.subheadline)
            }.padding(24)
        }
        .navigationTitle("Find a demo").navigationBarTitleDisplayMode(.inline)
        .task { ai.refreshAvailability() }
        .onChange(of: question) { _, _ in ai.reset(); followUp = nil; searched = false }
        .onReceive(ai.$solution) { solution in
            guard let solution else { return }
            if let demo = solution.demos.first { active = demo }
            else { followUp = solution }
        }
        .onDisappear { ai.cancel() }
        .sheet(item: $active) { DemoSession(demo: $0) }
        .sheet(isPresented: $create) { DemoCreationFlow(initialGoal: question) }
    }
    private func findDemo() { findDemo(goal: question) }
    private func findDemo(goal: String) {
        ai.reset(); followUp = nil; searched = true
        if let match = DemoRouting.matches(goal, demos: store.demos).first { active = match; return }
        ai.refreshAvailability()
        if ai.available { ai.findSolutions(goal: goal, family: "iPhone", demos: store.demos) }
    }
}
struct ChoiceButton: View {
    let title: String
    var symbol = "chevron.right"
    let action: () -> Void
    init(_ title: String, symbol: String = "chevron.right", action: @escaping () -> Void) {
        self.title = title; self.symbol = symbol; self.action = action
    }
    var body: some View {
        Button(action: action) {
            HStack { Text(title).font(.headline).multilineTextAlignment(.leading); Spacer(); Image(systemName: symbol) }
                .padding(20).frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.tomato.opacity(0.25)))
                .contentShape(RoundedRectangle(cornerRadius: 18))
        }.buttonStyle(.plain)
    }
}
struct ChoiceQuestion: View {
    let title: String
    let choices: [String]
    let answer: (String) -> Void
    @State private var custom = false
    @State private var text = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.title2.bold())
            ForEach(Array(choices.enumerated()), id: \.offset) { _, choice in ChoiceButton(choice) { answer(choice) } }
            if custom {
                TextField("Your answer", text: $text, axis: .vertical).textFieldStyle(.roundedBorder)
                Button("Continue") { answer(text) }.buttonStyle(.borderedProminent)
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || text.count > 180)
                if text.count > 180 { Text("Keep your answer under 180 characters.").font(.caption) }
            } else { Button("Write my own answer") { custom = true }.buttonStyle(.bordered) }
        }
    }
}
struct DemoCreationFlow: View {
    @EnvironmentObject var store: DemoStore
    @Environment(\.dismiss) private var dismiss
    var initialGoal = ""
    @State private var goal = ""
    @State private var stage = 0
    @State private var compound = false
    @State private var loaded = false
    @StateObject private var ai = OnDeviceAI()
    @State private var draft: Demo?
    @State private var practice: Demo?
    @State private var edit = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if stage == 0 {
                        ChoiceQuestion(title: "What do they want to do?", choices: ["Take better family photos", "Plan a trip", "Turn a photo into a project plan"]) { answer in
                            goal = answer; stage = 1
                        }
                    } else if stage == 1 {
                        ChoiceQuestion(title: "What kind of demo?", choices: ["One useful feature", "Combine apps into a solution"]) { answer in
                            compound = answer != "One useful feature"
                            if answer != "One useful feature" && answer != "Combine apps into a solution" { goal = String(goal.prefix(400)) + ". " + answer }
                            generate()
                        }
                    } else if let draft {
                        Text("Your demo is ready").font(.title2.bold())
                        Text(draft.title).font(.title3)
                        Text("AI draft · check the steps as you rehearse.").font(.caption).foregroundStyle(.secondary)
                        ChoiceButton("Try this demo", symbol: "play.fill") { store.put(draft); practice = draft }
                        ChoiceButton("Edit the steps", symbol: "pencil") { edit = true }
                        DisclosureGroup("Preparation") { ForEach(Array(draft.setup.enumerated()), id: \.offset) { _, item in Text(item).padding(.vertical, 4) } }
                    } else {
                        Text(ai.busy ? "Building your demo…" : "Let’s keep going").font(.title2.bold())
                        AIStatusView(ai: ai)
                        if !ai.busy {
                            if ai.available { ChoiceButton("Try again", symbol: "arrow.clockwise", action: generate) }
                            if let match = DemoRouting.matches(goal, demos: store.demos).first {
                                ChoiceButton("Try a related demo", symbol: "play.fill") { practice = match }
                            }
                            ChoiceButton("Write the steps myself", symbol: "pencil") { edit = true }
                        }
                    }
                    if stage < 2 { Button("Open full editor") { edit = true }.font(.subheadline) }
                }.padding(24)
            }
            .navigationTitle("Create a demo").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                if stage > 0 { ToolbarItem(placement: .topBarTrailing) { Button("Back") { ai.reset(); draft = nil; stage -= 1 } } }
            }
            .onAppear { if !loaded { loaded = true; goal = initialGoal; if !goal.isEmpty { stage = 1 } }; ai.refreshAvailability() }
            .onReceive(ai.$draft) { if let result = $0 { draft = result } }
            .onDisappear { ai.cancel() }
            .sheet(item: $practice) { DemoSession(demo: $0) }
            .sheet(isPresented: $edit) { DemoEditor(existing: draft, initialGoal: goal) }
        }
    }
    private func generate() {
        stage = 2; draft = nil
        ai.createDraft(goal: goal, product: "iPhone 18 Pro", compound: compound, demos: store.demos)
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
            (query.isEmpty || ([d.title, d.invitation] + d.products + d.topics + (d.keywords ?? [])).joined(separator: " ").localizedCaseInsensitiveContains(query))
        }
    }
    var content: some View {
        List {
            if matches.isEmpty { ContentUnavailableView.search(text: query) }
            Section("Single product or feature") {
                ForEach(matches.filter { !$0.isCompound }) { d in Button { active = d } label: { DemoRow(demo: d) }.buttonStyle(.plain) }
            }
            Section("Compound demos · connect features to a result") {
                ForEach(matches.filter(\.isCompound)) { d in Button { active = d } label: { DemoRow(demo: d) }.buttonStyle(.plain) }
            }
        }.navigationTitle(topic?.capitalized ?? "Demo library")
            .searchable(text: $query, prompt: "Product, interest, or feature")
            .sheet(item: $active) { DemoSession(demo: $0) }
    }
    var body: some View { if embedded { content } else { NavigationStack { content } } }
}
struct DemoRow: View {
    let demo: Demo
    var body: some View {
        VStack(alignment: .leading, spacing: 6) { Text(demo.title).font(.headline); Text(demo.products.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary); Text(demo.status).font(.caption2).foregroundStyle(Color.tomato) }.padding(.vertical, 6)
    }
}
struct DemoSession: View {
    @EnvironmentObject var store: DemoStore
    @Environment(\.dismiss) var dismiss
    let demo: Demo
    @State private var started = false
    @State private var step = 0
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if !started {
                        Text(demo.title).font(.title.bold())
                        Text("Pick up a phone and try it with me.").font(.title3)
                        Button(store.state.progress[demo.id, default: []].isEmpty ? "Let’s try it" : "Continue demo") {
                            step = demo.steps.indices.first { !store.state.progress[demo.id, default: []].contains($0) } ?? 0
                            started = true
                        }.buttonStyle(.borderedProminent).controlSize(.large).disabled(demo.steps.isEmpty)
                        DisclosureGroup("Before you start") {
                            VStack(alignment: .leading, spacing: 12) {
                                Text(demo.invitation)
                                ForEach(Array(demo.setup.enumerated()), id: \.offset) { _, item in Text(item) }
                            }.padding(.top, 12)
                        }
                        if demo.status.localizedCaseInsensitiveContains("draft") { Text("Draft · rehearse before customer use.").font(.caption).foregroundStyle(.secondary) }
                    } else if step < demo.steps.count {
                        Text("Step \(step + 1) of \(demo.steps.count)").font(.subheadline).foregroundStyle(.secondary)
                        ProgressView(value: Double(step + 1), total: Double(demo.steps.count))
                        Text(demo.steps[step]).font(.title2)
                        Text("Let them try.").font(.subheadline).foregroundStyle(.secondary)
                        Button(step == demo.steps.count - 1 ? "Finish walkthrough" : "Next step") {
                            if !store.state.progress[demo.id, default: []].contains(step) { store.toggle(demo.id, step) }
                            step += 1
                        }.buttonStyle(.borderedProminent).controlSize(.large)
                        if step > 0 { Button("Previous step") { step -= 1 }.buttonStyle(.bordered) }
                    } else {
                        Text("Did that help?").font(.title.bold())
                        ChoiceButton("Yes · finish demo", symbol: "checkmark") { store.finish(demo.id); dismiss() }
                        ChoiceButton("Try it again", symbol: "arrow.clockwise") { step = 0 }
                        ChoiceButton("Find another demo", symbol: "magnifyingglass") { dismiss() }
                        Text("Restore any settings or sample content you changed.").font(.caption).foregroundStyle(.secondary)
                    }
                    DisclosureGroup("Details & sources") {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(demo.status).font(.caption)
                            Text(demo.products.joined(separator: " · ")).font(.caption)
                            ForEach(demo.sources, id: \.self) { source in
                                if let url = URL(string: source), ["https", "http"].contains(url.scheme ?? "") { Link(url.host ?? "Source", destination: url) }
                            }
                        }.padding(.top, 12)
                    }.font(.subheadline)
                }.padding(24)
            }
            .navigationTitle("Try it together").navigationBarTitleDisplayMode(.inline)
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
    @State private var active: Demo?
    @State private var editing: Demo?
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button("Create your own demo", systemImage: "plus.circle") { editor = true }
                    Text("Combine steps from your library, then edit them into a story for your customer.").font(.subheadline).foregroundStyle(.secondary)
                }
                Section("Your editable demos") {
                    if store.state.custom.isEmpty { Text("Your saved walkthroughs will appear here.").foregroundStyle(.secondary) }
                    ForEach(store.state.custom) { d in
                        VStack(alignment: .leading, spacing: 10) {
                            DemoRow(demo: d)
                            HStack {
                                Button("Practice") { active = d }
                                Spacer()
                                Button("Edit") { editing = d }
                            }.buttonStyle(.bordered)
                        }
                    }
                }
            }.navigationTitle("Demo studio")
                .sheet(isPresented: $editor) { DemoCreationFlow() }
                .sheet(item: $editing) { DemoEditor(existing: $0) }
                .sheet(item: $active) { DemoSession(demo: $0) }
        }
    }
}
struct DemoEditor: View {
    @EnvironmentObject var store: DemoStore
    @Environment(\.dismiss) var dismiss
    var existing: Demo? = nil
    var initialGoal: String = ""
    @State private var title = ""
    @State private var product = "iPhone 18 Pro"
    @State private var topic = ""
    @State private var kind = "single"
    @State private var loaded = false
    @State private var invitation = ""
    @State private var setup = ""
    @State private var steps = ""
    @State private var source = ""
    @State private var combine = false
    @State private var assistant = false
    @State private var rehearsal: Demo?
    @StateObject private var ai = OnDeviceAI()
    @State private var proposedDraft: Demo?
    @State private var draftStatus = "Personal draft · rehearse before use"
    func lines(_ text: String) -> [String] { text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty } }
    var valid: Bool { !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !lines(steps).isEmpty && !lines(product).isEmpty }
    var body: some View {
        NavigationStack {
            Form {
                Section("1 · Discover the goal") {
                    TextField("Demo title", text: $title)
                    TextField("Products · one per line", text: $product, axis: .vertical)
                    TextField("Purpose or topic", text: $topic)
                    TextField("Customer goal & invitation", text: $invitation, axis: .vertical)
                    Picker("Demo scope", selection: $kind) {
                        Text("Single product or feature").tag("single")
                        Text("Compound solution").tag("compound")
                    }
                }
                Section("Draft it with AI") {
                    AIStatusView(ai: ai)
                    Text("Draft from the goal above.").font(.subheadline)
                    Button("Generate a walkthrough", systemImage: "sparkles") {
                        ai.createDraft(goal: invitation, product: product, compound: kind == "compound", demos: store.demos)
                    }.disabled(!ai.available || ai.busy || !AIContext.validGoal(invitation) || lines(product).isEmpty)
                    Text("Goal: \(invitation.count)/600 characters.").font(.caption).foregroundStyle(.secondary)
                }
                Section("2 · Prepare · one requirement per line") { TextEditor(text: $setup).frame(minHeight: 80) }
                Section("3 · Build the walkthrough · one step per line") {
                    Button("Find related demos", systemImage: "sparkles") { assistant = true }
                    Button("Add steps from another demo") { combine = true }
                    TextEditor(text: $steps).frame(minHeight: 220)
                }
                DisclosureGroup("Source links") { TextEditor(text: $source).frame(minHeight: 80).textInputAutocapitalization(.never).autocorrectionDisabled() }
            }.buttonStyle(.borderless).navigationTitle(existing == nil ? "Create a demo" : "Edit your demo")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Save & practice") {
                        let demo = Demo(id: existing?.id ?? UUID().uuidString, title: title.trimmingCharacters(in: .whitespacesAndNewlines), products: lines(product), topics: lines(topic), invitation: invitation, setup: lines(setup), steps: lines(steps), sources: lines(source), status: draftStatus, kind: existing?.kind, scope: kind)
                        store.put(demo); rehearsal = demo
                    }.disabled(!valid) }
                }
                .onAppear {
                    guard !loaded else { return }; loaded = true
                    if let d = existing {
                        title = d.title; product = d.products.joined(separator: "\n"); topic = d.topics.joined(separator: "\n")
                        invitation = d.invitation; setup = d.setup.joined(separator: "\n"); steps = d.steps.joined(separator: "\n")
                        source = d.sources.joined(separator: "\n"); kind = d.isCompound ? "compound" : "single"; draftStatus = d.status
                    } else { invitation = initialGoal }
                }
                .onChange(of: ai.draft) { _, draft in proposedDraft = draft }
                .onChange(of: invitation) { _, _ in ai.reset() }
                .onChange(of: product) { _, _ in ai.reset() }
                .onChange(of: kind) { _, _ in ai.reset() }
                .onDisappear { ai.cancel() }
                .sheet(item: $proposedDraft) { draft in
                    AIDraftReview(demo: draft) {
                        title = draft.title; invitation = draft.invitation
                        setup = draft.setup.joined(separator: "\n"); steps = draft.steps.joined(separator: "\n")
                        source = draft.sources.joined(separator: "\n"); kind = draft.kind ?? "single"
                        draftStatus = draft.status; proposedDraft = nil
                    }
                }
                .sheet(item: $rehearsal, onDismiss: { dismiss() }) { DemoSession(demo: $0) }
                .sheet(isPresented: $assistant) {
                    DemoAssistant(demos: store.demos.filter { $0.id != existing?.id }) { selected in
                        if !lines(steps).isEmpty || Set(selected.compactMap { $0.demo?.id }).count > 1 { kind = "compound" }
                        steps = (lines(steps) + selected.map { step in
                            step.requiresVerification ? "[Needs verification] " + step.text : step.text
                        }).joined(separator: "\n")
                        setup = (lines(setup) + selected.flatMap { $0.demo?.setup ?? [] }).uniqued().joined(separator: "\n")
                        source = (lines(source) + selected.flatMap { $0.demo?.sources ?? [] }).uniqued().joined(separator: "\n")
                        if selected.contains(where: \.requiresVerification) { draftStatus = "Assisted draft · verify details and rehearse before use" }
                    }
                }
                .sheet(isPresented: $combine) {
                    NavigationStack { List(store.demos) { d in Button(d.title) {
                        if !lines(steps).isEmpty || d.isCompound { kind = "compound" }
                        product = Array(Set(lines(product) + d.products)).sorted().joined(separator: "\n")
                        topic = Array(Set(lines(topic) + d.topics)).sorted().joined(separator: "\n")
                        steps = (lines(steps) + d.steps).joined(separator: "\n")
                        setup = Array(Set(lines(setup) + d.setup)).sorted().joined(separator: "\n")
                        source = Array(Set(lines(source) + d.sources)).sorted().joined(separator: "\n")
                        combine = false
                    } }.navigationTitle("Choose steps").toolbar { Button("Cancel") { combine = false } } }
                }
        }
    }
}
