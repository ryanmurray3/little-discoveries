---
status: accepted
---

# Use Apple’s on-device model with a guided fallback

Little Discoveries uses Apple Foundation Models for the Conversational Editor when the system language model is available at runtime, with iPhone 18 Pro as the primary device for testing the full flow. The Guided Editor provides on-device related-demo matching and manual step reuse on iPhone 14 and whenever the model is unavailable, preserving the editor’s input when switching modes. This keeps the first release usable offline across both device tiers while taking advantage of on-device generation on eligible phones.

## Behavior to verify

- On iPhone 18 Pro with the model ready, a request for a Notes → Maps → Pages itinerary asks only for missing details, then produces an editable outline that respects the confirmed starting point, app sequence, and finished result.
- The outline links reused steps to their source demos, marks newly suggested steps for verification, and gives a short reason for each optional change. The editor chooses what to keep before saving a personal draft for rehearsal.
- On iPhone 14, the editor can enter the starting point and finished result, request related demos, and reuse steps through the picker. An eligible phone with the model unavailable offers the same Guided Editor and retains the entered text.
