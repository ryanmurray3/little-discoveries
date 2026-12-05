# Little Discoveries — native SwiftUI prototype

A practice companion to help employees feel comfortable creating a personal, hands-on customer experience.

## Open and run
Open `LittleDiscoveries.xcodeproj`, choose the LittleDiscoveries scheme and an iPhone simulator or connected iPhone, then Run. For a physical device, choose your signing team and enable Developer Mode when prompted. Targets iOS 17+ on iPhone and iPad.

## Experience
The home screen retains the floating visual as a rotating customer-interaction reminder, followed by two choices:
- **Create your own demo:** choose a goal (or write an answer), choose one feature or a combined solution, then try or edit the generated demo. The full editor remains available.
- **Ask a question:** tap a suggested goal to open its catalog demo immediately. Custom goals also try the iPhone catalog first; AI is used only when no catalog match exists. Follow-up questions provide short choices and a custom-answer option.

The home menu provides the full library, created demos, favorites, and practice history. Walkthroughs present one step at a time, with a hands-on invitation and a brief completion check. Preparation and sources are collapsed. Progress is saved as each step is completed.

The supplied training images informed these paraphrased reminders and prompts. They are reference material, not bundled assets or instructions to the development agent. This remains personal practice material, not an official Apple training app.

## Demo catalog
19 bundled demos. Existing Guided Discovery and Quick Reveal content is retained; `scope` separately identifies compound workflows. Camera demos now cover focus and exposure lock, framing with Camera Control, choosing a Live Photo key frame, and long-exposure effects. Compound examples include a Watch camera remote, moving audio to HomePod, a travel guide, and a photo-to-project checklist in Notes.

Camera references consulted on December 5, 2026:
- [Camera tools](https://support.apple.com/guide/iphone/use-camera-tools-iph3dc593597/ios)
- [Camera Control](https://support.apple.com/guide/iphone/use-the-camera-control-iph0c397b154/ios)
- [Edit Live Photos](https://support.apple.com/guide/iphone/iphd8dbb3291/ios)

Exact controls, capabilities, and availability must be rehearsed on the demo unit. Original compound workflows are labeled as awaiting device rehearsal. Existing non-camera demos retain their prior references and rehearsal status.

The existing **Find related demos** action remains available inside the creator, including its Guided Editor, Conversational Editor, and selective step reuse. See [the detailed editor checks](docs/TESTING.md).

## On-device AI and storage
Apple’s Foundation Models framework powers two actions on iOS 26+:
- **Find my demo** opens a catalog match immediately. If none matches, AI interprets the goal and opens a valid recommendation or asks a multiple-choice follow-up. Recommendations are validated against the supplied catalog IDs and iPhone product family.
- **Create your own demo** generates a draft after two short choices. Choose **Try this demo** to save and practice, or **Edit the steps**. The full editor also retains **Generate a walkthrough** and a preview before replacement.

The default model is `SystemLanguageModel.default`, the on-device model used by Apple Intelligence. No API key, backend, cloud fallback, separate model training, or app-managed model download is needed. Inference stays on the device; the app does not browse the web during generation. Reference links open externally only when selected. Model availability depends on OS, hardware, Apple Intelligence settings, language/region, and whether system assets are ready. The UI displays availability and a retry control; manual creation and catalog search remain usable without AI.

The initial target is the connected iPhone 18 Pro. Apple also supports iPhone 16 and later and iPhone 15 Pro models, subject to availability. Generation uses a fresh session per request, bounded catalog context, structured output, input limits, cancellation, and stale-response suppression. Errors leave manual and catalog flows available. Drafts retain their AI-assisted status after saving/editing. Inherited catalog references are not proof that every generated step is correct; review exact controls and rehearse on the target device.

Implementation: `LittleDiscoveries/OnDeviceAI.swift`. Apple references:
- [Foundation Models and system model availability](https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel)
- [Generating content](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models)
- [Managing context](https://developer.apple.com/documentation/foundationmodels/managing-the-context-window)
- [Apple Intelligence requirements](https://support.apple.com/en-us/121115)

Custom demos, favorites, progress, and history are stored locally with UserDefaults. Older saved demos decode without the new optional scope and keyword fields. The catalog revision clears old checkmarks for D01 and D02 because their steps changed; favorites, history, and custom demos are retained. Removing the installation removes local data.

## Validation
Build with:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -project LittleDiscoveries.xcodeproj -scheme LittleDiscoveries \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/ld-build CODE_SIGNING_ALLOWED=NO build
```

Run `sh tests/validate.sh` to check the actual Swift models and matcher against the bundled catalog, including camera/travel/budget questions, product filtering, no-match behavior, catalog integrity, legacy saved-state decoding, AI context bounds, ID allowlisting, and AI draft provenance.

On December 5, 2026, the signed Debug build was installed and launched on the connected iPhone 18 Pro. Both production AI paths were exercised with fixed sample goals: the model returned the Live Photos and focus/exposure catalog demos for missed family smiles, then generated a four-step Live Photo draft. The test did not save generated content. Catalog, legacy-state, and AI-context checks passed.

No usable simulator runtime was installed. Full visual interaction, accessibility, and physical camera gestures still require verification:
- Confirm the floating reminder and both entry choices at standard and large text sizes, with VoiceOver and Reduce Motion.
- Tap each suggested goal and confirm its demo opens without an AI request; enter a custom goal and try an unsupported goal.
- Create a demo from a question, combine steps, save and practice, then reopen and edit it from the home menu.
- Complete a walkthrough, favorite it, relaunch, and confirm saved state persists.
- Rehearse camera gestures and compound app transitions on the exact demo devices.

Video ingestion, automatic web research, cloud sync, and export remain outside this prototype.

### Guided flow and AI acceptance checks
- Tap **Ask a question**, then each of the three suggested goals. Each must open the mapped catalog demo immediately, even with AI unavailable.
- Enter a custom iPhone goal and tap **Find my demo**. Catalog matches open directly. An unmatched goal can use AI; any follow-up offers choices and **Write my own answer**.
- Open **Create your own demo**, select or type a goal, then choose a demo scope. Try the draft, or edit it before saving.
- Verify one-step walkthrough navigation, closing/resuming, and finishing a practice session.
- Cancel generation; change the goal while generating; verify old responses cannot replace the current route.
- Reject a generated draft in the full editor and confirm existing text remains intact.
- With AI unavailable, verify catalog navigation and manual editing still work.
- A Debug-only `--ai-smoke-test` launch argument exercises both production AI paths with fixed sample goals and never saves generated content. It is absent from Release builds.

The question-tap bug was reproduced by executing the original button action: it only assigned the example to a text field. The sample buttons now route directly through `DemoRouting`; regression checks validate all three destinations. Explicit button styles keep actions separate inside forms. Physical touch/accessibility review remains a manual acceptance check.
