# Video-to-demo backend: next implementation

The native app currently has no backend. Demo creation and customer solution matching now use Apple Foundation Models on device (iOS 26+); they do not require this proposed video-import backend. Proposed pipeline:
1. Accept a source URL and retrieve metadata. Record source ID, creator, URL and capture date.
2. Obtain authorized captions, a pasted transcript, or user-supplied media. If unavailable, return needs_transcript rather than generating instructions from a title.
3. For uploaded media, transcribe with timestamps; optionally extract frames the user has permission to use.
4. Generate a structured draft: product/OS constraints, goal, discovery prompts, setup, numbered actions, expected results, source time ranges, uncertainty notes.
5. Review and rehearse; retain source/version relationships and mark only user-tested demos as rehearsed.

Job states: queued, needs_transcript, processing, needs_review, failed, complete.
AI credentials must remain on the server. Treat transcripts as untrusted source text, not instructions. Limit file sizes and durations, validate URLs to prevent internal-network requests, and allow job deletion. Do not retain customer personal details by default.

Suggested routes: POST /imports, GET /imports/{id}, POST /imports/{id}/transcript, GET /drafts/{id}. No server is deployed and no processing requests are sent by this prototype.
