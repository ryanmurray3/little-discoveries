// Run through tests/validate.sh, which extracts the actual model and matcher.
let catalog = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: URL(fileURLWithPath: "LittleDiscoveries/catalog.json")))
assert(Set(catalog.demos.map(\.id)).count == catalog.demos.count)
assert(catalog.demos.allSatisfy { !$0.steps.isEmpty && !$0.products.isEmpty })
assert(catalog.facts.allSatisfy { fact in catalog.demos.contains { $0.id == fact.demoID } })
func ids(_ question: String, family: String = "Any product") -> [String] {
    DemoMatcher.matches(question, demos: catalog.demos, family: family).map(\.id)
}
assert(ids("How can I take better family photos?").contains("D01"))
assert(ids("How can I plan a trip?").contains("travel-story"))
assert(ids("How can I work out a budget?").first == "D03")
assert(ids("photos", family: "HomePod").isEmpty)
assert(ids("quantum entanglement").isEmpty)
assert(ids("How can I?").isEmpty)
assert(ids("CAMERA").contains("D02"))
assert(catalog.demos.first { $0.id == "photo-to-note" }!.isCompound)
let legacy = Data(#"{"custom":[{"id":"old","title":"My demo","products":["iPhone"],"topics":[],"invitation":"Try","setup":[],"steps":["First"],"sources":[],"status":"Draft"}],"favorites":["old"],"progress":{"old":[0]},"visits":[]}"#.utf8)
let state = try JSONDecoder().decode(SavedState.self, from: legacy)
assert(state.custom.first!.kind == nil && state.custom.first!.keywords == nil)
assert(state.favorites.contains("old") && state.progress["old"] == [0])
let restored = try JSONDecoder().decode(SavedState.self, from: JSONEncoder().encode(state))
assert(restored.custom == state.custom)
print("Passed catalog integrity, question matching, product filtering, no-match, and legacy saved-state checks (\(catalog.demos.count) demos).")

let candidates = AIContext.candidates(goal: "family photos", family: "iPhone", demos: catalog.demos)
assert(!candidates.isEmpty && candidates.count <= 18)
assert(candidates.allSatisfy { $0.products.contains { $0.contains("iPhone") } })
assert(AIContext.selected(["D01", "invented-id", "D01"], from: candidates).map(\.id) == ["D01"])
assert(AIContext.selected(["D03"], from: candidates).isEmpty)
assert(!AIContext.validGoal("   ") && !AIContext.validGoal(String(repeating: "x", count: 601)))
assert(AIContext.validGoal("Help me photograph my garden"))
let contextData = Data(try AIContext.catalogJSON(candidates, detailed: false).utf8)
let rows = try JSONSerialization.jsonObject(with: contextData) as! [[String: String]]
assert(rows.count == candidates.count && rows.allSatisfy { $0["steps"] == nil })
let detailed = try AIContext.catalogJSON(Array(candidates.prefix(2)), detailed: true)
assert(detailed.contains("steps") && detailed.contains("setup"))
var aiDemo = catalog.demos[0]
aiDemo.status = "AI-assisted draft · verify details and rehearse before use"
let aiRoundTrip = try JSONDecoder().decode(Demo.self, from: JSONEncoder().encode(aiDemo))
assert(aiRoundTrip.status == aiDemo.status)
print("Passed AI context bounds, product filtering, ID allowlist, JSON encoding, input limits, and draft provenance checks.")

for sample in DemoQuestion.examples {
    let openedDemo = DemoRouting.demo(for: sample, in: catalog.demos)
    assert(openedDemo?.id == sample.demoID, "A sample tap must immediately route to its catalog demo")
}
assert(DemoRouting.matches("better family photos", demos: catalog.demos).contains { $0.id == "live-photo-moment" })
assert(DemoRouting.matches("quantum entanglement", demos: catalog.demos).isEmpty)
print("Passed immediate sample-question routing and custom-goal catalog fallback checks.")
