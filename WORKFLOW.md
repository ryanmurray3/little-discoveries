# Little Discoveries project workflow

Use the stages that fit the change. Keep decisions, implementation scope, and verification easy for someone else to pick up.

- [ ] `/grill-with-docs` while the idea is still fuzzy
- [ ] `/prototype` when talking is not enough
- [ ] `/handoff` when the work needs a fresh context
- [ ] `/to-spec` to capture the shape while it is fresh
- [ ] `/to-tickets` to make the work reviewable
- [ ] Sandcastle when an agent needs a safer place to work
- [ ] `/code-review` and `/improve-codebase-architecture` to make the next run easier

Capture agreed catalog terms in [GLOSSARY.md](GLOSSARY.md) and significant architecture decisions in [docs/adr](docs/adr). Link the relevant spec or ticket in each pull request. Include the build result, the scenarios checked, and any device testing still required.

For catalog changes, record the Apple source and rehearse on the target device before marking a walkthrough ready for customer use. For editor changes, exercise the Guided Editor and the Conversational Editor on their supported paths using the [device test scenarios](docs/TESTING.md).
