# A21 — Data Report: diagnostic and development export

Status: approved requirements / implementation contract. This document does not claim the feature is implemented.

## Goal

Provide a lightweight, privacy-safe diagnostic bundle that gives a developer enough technical evidence to investigate failures, trace their causes, and verify fixes across a MyAI app session.

The report is generated on demand from continuously persisted, bounded technical events. It must not depend on a clean app shutdown to preserve the evidence.

## User workflow

1. MyAI starts a new session at launch and records a session-start event.
2. During use, the app records allow-listed technical events asynchronously and with bounded storage.
3. In Settings, the user opens **Data Report** and chooses **Generate report and close MyAI**.
4. MyAI stops new user-facing work, flushes diagnostic events, runs safe health checks, assembles and validates the report.
5. Android's Storage Access Framework opens the system folder/document picker. The user chooses the destination.
6. MyAI writes a uniquely named ZIP, verifies it, confirms the saved location/name, then closes.
7. If the user cancels, the destination is unavailable, or export fails, MyAI remains open and preserves the report internally for retry.

Do not rely on Android always delivering a termination callback. Persist events as they occur; on next launch, mark an unclosed prior session as interrupted and include that fact in its report.

## Required report contents

The ZIP contains:
- `report.json`: versioned structured report, app/build/device/runtime metadata, session boundaries, health-check outcomes, subsystem status and timings.
- `summary.txt`: concise developer-facing summary, failures, warnings, suspected impact and report limitations.
- `events.jsonl`: ordered, timestamped technical events with severity, stable event code, subsystem, duration where relevant, outcome, and redacted exception/stack information.
- `manifest.json`: report/schema version, generated time, file sizes and SHA-256 hashes.

Capture, where available:
- App startup, lifecycle, route/screen transitions and session interruption.
- BODY composition, module registration, dependency availability and module communication outcomes.
- Brain context/retrieval/inference operation boundaries, durations, result status and error category.
- Personality interpretation operation boundaries, durations, result status and error category.
- Memory/SQLite open, schema/migration, read/write transaction outcomes, integrity checks and recovery outcomes. Record counts/status only; never record stored content.
- Model discovery/load/unload, model identity/version/hash where available, inference duration, token counts/rates where available, timeout/failure category and memory pressure.
- Speech permission/availability, listening start/end, recognition status and duration, TTS start/end, interruption and error category. Never audio or transcript.
- Performance timings, slow operations, app memory/low-memory signals where available, and relevant device/runtime metadata.
- Build version, build number, source revision when supplied at build time, diagnostic schema version and feature/configuration flags that are safe to disclose.
- Bounded event context immediately before and after a failure, plus correlation/session IDs.

Do not claim information is captured if the current module does not expose it. Mark it as unavailable/unsupported rather than inventing values.

## Privacy and security

Use an allow-list projection for exported fields. Never export:
- Conversation text, prompts, generated answers, transcripts or clipboard content.
- Orientation answers, Personality profile, Memory content or provenance source text.
- User names, contact details, precise location or unrelated personal files.
- Passwords, API keys, tokens, cookies, auth headers or secret configuration.
- Audio recordings, microphone payloads or raw speech data.

Do not store raw exception messages without sanitisation. Prefer stable error codes, exception types and filtered stack frames. Scrub file paths and arbitrary strings that could contain user data. Include only technical metadata required for debugging. Diagnostic capture must not change Brain, Personality or Memory state.

## Lightweight implementation constraints

- Add a `DiagnosticsPort` to the BODY composition boundary; UI widgets must not own diagnostic engines or file-writing logic.
- Separate event recording, health checks, privacy projection, report assembly/hash, and Android destination/export adapter.
- Keep capture asynchronous, bounded and non-blocking. Define explicit event count/byte caps and retention/rotation for internal logs.
- Keep report generation deterministic and testable without Android storage.
- Use Android Storage Access Framework via a native platform adapter or a maintained compatible plugin; do not request broad storage permissions or assume a filesystem path.
- Use unique timestamped filenames; never overwrite an existing user export.
- Never delete user-exported files during rotation.
- No network upload, paid service, cloud dependency or automatic sharing.
- Preserve minSdk 26 and the approved 0.3.6 visual baseline. UI change is limited to adding the Data Report settings entry/action in the existing style.

## Close/export safety

The explicit close action must generate the report before closing. Only close after the selected destination confirms a complete write and archive verification. On cancel/failure, keep the app open, keep the internal report available, and show a retry path. Background/force-stop handling is best-effort; persisted event capture and interrupted-session detection are mandatory.

## Acceptance tests

1. A session records ordered start/activity/end events; an uncleanly ended session is marked interrupted on next launch.
2. Event capture is bounded, asynchronous and does not block chat, speech or navigation.
3. Export contains all four required files and valid SHA-256 hashes.
4. Schema/version/build/device/session metadata are present or explicitly marked unavailable.
5. Tests prove that seeded chat text, answer text, Memory content/provenance, transcripts and fake secrets do not appear anywhere in ZIP contents.
6. Exception/stack sanitisation removes arbitrary message/path/secret material while retaining useful type, code and safe frames.
7. Export cancel, revoked destination, low storage, interrupted write, corrupt archive and duplicate filename cases fail safely without closing the app or losing the internal report.
8. Successful export is verified before app close; the user sees the chosen filename/location.
9. No diagnostic operation writes to or mutates Memory, Personality profile or conversation tables.
10. Existing tests and Android build pass; smoke-test on Xperia L3 / Android 8.1 (API 27).

## Delivery sequence

MVP for the next candidate build:
1. DiagnosticsPort and bounded technical event store/session lifecycle.
2. Privacy-safe report model, JSON/text summary, manifest and ZIP.
3. SAF destination picker, verified save, retry/cancel handling and close-after-success.
4. Data Report entry in existing Settings/Diagnostics UI.
5. Unit/privacy/export tests and CI Android build.

Follow-up instrumentation can add deeper module-specific timings as Brain, Personality, Memory and voice ports expose them. Do not delay the MVP for telemetry that the current architecture cannot safely provide.
