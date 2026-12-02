# Little Discoveries

Little Discoveries is a SwiftUI app for creating and rehearsing hands-on demos of Apple products. Each demo gives the customer a goal, something to try, and a result they can see. The library includes longer Guided Discoveries and short Quick Reveals for new capabilities.

## What’s in this build

- Browse and search the bundled catalog by product or topic. Save favorites and track rehearsal progress.
- Create a personal demo, reuse steps from an existing walkthrough, and save drafts locally.
- Use the **Guided Editor** to enter a starting point and finished result, find related demos with on-device text matching, and pick steps to reuse.
- On devices where Apple’s on-device language model is ready, use the **Conversational Editor** to clarify a request and propose an editable walkthrough. Reused steps link to their source. New steps are marked for verification and optional suggestions include a reason.
- Explore Quick Reveals for iPhone Duo and the iPhone 18 Pro models. Rehearse the catalog on the relevant hardware before customer use.

## Build and run

Open `LittleDiscoveries.xcodeproj` with Xcode 26 or later, choose the **LittleDiscoveries** scheme, select an iOS simulator or paired iPhone, and press **⌘R**. The app targets iOS/iPadOS 17 and later. A physical device build needs a development team selected under **Signing & Capabilities**. The app appears as **Discoveries Test** on the device.

Use iPhone 18 Pro with Apple Intelligence ready to test the conversational flow. The Guided Editor and manual picker are also available when the language model is unavailable, including on iPhone 14. The app keeps drafts and rehearsal history locally and requires no API key.

See [device test scenarios](docs/TESTING.md), [catalog terminology](GLOSSARY.md), and the [editor architecture decision](docs/adr/0001-on-device-editor-assistance.md).

## Future builds

1. Verify the guided and conversational editor flows on physical devices, rehearse the new catalog entries, and record compatibility by device and OS.
2. Improve related-demo ranking with reviewed examples, including requests with weak or partial catalog matches.
3. Expand shared walkthroughs as device-specific prerequisites and steps are verified.
4. Evaluate semantic search for browsing and a TestFlight pilot after the authoring and rehearsal flows are stable.

Little Discoveries is an independent project. Product references and source links are provided for practice and verification.

Project governance is documented in [Workflow](WORKFLOW.md).
