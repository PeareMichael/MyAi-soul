# MyAI – The Foundation 0.4.0 consolidation status

## Candidate
- Candidate branch: `consolidation/0.4.0-master-candidate`
- Starting source: `integration/0.4.0-foundation`
- Target: Foundation 0.4.0, pending verification and user acceptance.
- This is a protected working candidate, not the promoted master.

## Agreed target versions
- Foundation: 0.4.0
- BODY: 0.3.8
- Brain: 0.0.1 (user-confirmed correct version)
- Personality Generator: 0.0.1 (user-designated new Personality master)

## Verified source findings
- The integration source branch exists: `integration/0.4.0-foundation`.
- BODY source branch exists: `development/0.3.8-body`.
- Personality source branch exists: `personality/development-0.0.1`.
- The integration candidate contains the BODY ports, Brain integration port/core, Personality Generator 0.0.1 package, Flutter application and integration tests.
- The candidate's Android package version is `0.4.0+3`.
- The integration manifest says the Personality 0.0.1 package is loaded from `../personality_generator_0_0_1`.

## Unfinished verification
1. Brain version discrepancy is resolved: the user confirmed 0.0.1 is correct. The independent Brain master and integrated Dart Brain core both declare 0.0.1. Preserve the independent master unchanged.
2. Personality 0.0.1 is currently on `personality/development-0.0.1`; its README calls it a development version and says Personality 0.0.0 remains the protected master. The user has since designated 0.0.1 as the new master. Promote it only after its tests and master-copy preservation are verified.
3. The integration manifest itself records unfinished BODY dependency injection, missing separate raw-source provenance on the Memory save path, and an incomplete conversation experience-to-Memory commit path.
4. The exact 0.4.0 commit's CI/workflow evidence and Android artifact have not yet been verified.
5. Visual equivalence against the protected Foundation 0.3.6 baseline and physical-device testing remain outstanding.

## Preservation rules
- Do not change Foundation 0.3.6, 0.3.7, 0.3.9, BODY 0.3.8, or the independent Brain/Personality source branches while building this candidate.
- Do not move the default branch or promote 0.4.0 until all blocking checks pass and the user accepts the candidate.


## BODY dependency-injection progress (2026-12-12)

Completed in the isolated candidate branch:
- `LocalStore` now implements `BodyPersistencePort`, converting SQLite rows into module-neutral BODY message and memory records.
- The Foundation screen now uses the persistence port for chat message writes and user-saved memories.
- Added `PlatformBodySpeech` as the Android implementation of `BodySpeechPort`.
- Speech recognition, text-to-speech, UK-English voice selection, and voice persistence are now routed through the speech adapter.
- The Foundation screen now holds the speech dependency through the `BodySpeechPort` interface.
- Existing UI widgets and layout code were not intentionally changed.

Not yet complete:
- Brain and Personality runtime implementations still need to be assembled behind their ports.
- `FoundationBodyModules` is not yet the single composition root for all four modules.
- The conversation-to-Memory experience commit loop remains outstanding.
- No Flutter/Dart test or Android build has been run in this environment. The repository's existing GitHub Actions test workflow runs Python tests only and is not configured to validate this Flutter app.
- Physical-device voice, persistence, and visual regression tests remain outstanding.

Relevant candidate commits:
- Persistence adapter and interface implementation: `050c10c3d1abcac764431c8f715f22655347a990`
- Android speech adapter: `8ee92d028fb7c52c8b08b5eec8b2358f4907532a`
- Speech adapter voice persistence correction: `4360aba325585464e64e0c5e557c9260bf70993d`
- BODY speech wiring: `9c5ed08569db10bb709dc365f4b1a68b9ef64932`
- Persistence interface wiring and cleanup: `be1a7c00a5b52fbf25dfcfe49ebb47c17030a51e`

These are candidate-branch changes only. No protected master or source branch has been modified or promoted.


## BrainPort integration progress (2026-12-12)

Completed in the isolated candidate branch:
- Added `LocalFoundationBrain`, an implementation of the BODY's `BrainPort` contract.
- The adapter owns conversation prompt assembly and relevant-memory retrieval while receiving the already-loaded local model through an injected generator callback.
- Wired chat responses through `BrainPort`; the BODY now passes conversation, user message, developing profile and stored memories rather than assembling the Brain prompt itself.
- Brain lifecycle is initialized after the local model loads and disposed with the screen.
- Added a focused Flutter unit test covering Brain lifecycle, memory context hand-off and reply delivery.

Still outstanding:
- Personality Generator runtime adapter and integration through `PersonalityGeneratorPort`.
- A single `FoundationBodyModules` composition root for Brain, Personality, persistence and speech.
- Run Flutter/Dart tests, static analysis and Android build; these have not yet been executed. The new BrainPort test is committed but is not yet verified as passing.
- Conversation-to-Memory experience commit loop and provenance work remain separate outstanding tasks.

Latest relevant candidate commits:
- BrainPort adapter: `284739524ab75ea3d8c565d60514b21cab393fb9`
- BrainPort adapter test: `a0b7b72a7292ff2a1007ec5e8f986ca460102a3e`
- BrainPort chat wiring: `f688023783f49e22ddc4eb1c1d3b82e9ae2a072e`

All changes remain on `consolidation/0.4.0-master-candidate`. No protected master, independent Brain master, or Personality master has been changed or promoted.


## Brain review corrections (2026-12-12)

Applied on the isolated `consolidation/0.4.0-master-candidate` branch:
- Fixed the BrainPort lifecycle race: an in-flight model response can no longer change a disposed Brain back to `ready`.
- A response completing after disposal is discarded rather than emitted to the caller.
- A disposed Brain cannot be reinitialized or used for another response.
- Restored explicit grounding rules in the conversation system prompt: distinguish current-conversation evidence, user-provided Memory and general knowledge; never invent personal memories; when personal information is not supported, say it is not known from what the user has taught MyAI and ask one clear question; acknowledge conflicting evidence.
- Expanded the BrainPort tests to cover disposal during generation, terminal disposal behaviour and the grounding instructions.

Commits for these corrections:
- Lifecycle race fix: `9f60c1e02683eb4e0f411f416c2508062dbdeded`
- Grounding prompt correction: `10decb225fb6c6b59cd588e8e4c02e8d7477a78f`
- Lifecycle and grounding regression tests: `bf23c299a62b717d94931252a8b855eb0f7a716d`
- Grounding test correction: `aa5a02e8c6ccd715c293b611b8a507e0be9ede7c`

Verification status:
- Changes are committed to the candidate branch only.
- Flutter tests, Dart analysis and Android build have not been run in this environment. The new tests are added but are not yet confirmed passing.
- No protected Foundation master, independent Brain master or Personality master was modified or promoted.


## Thinking interface and imagined-memory handling (2026-12-12)

Implemented on the isolated `consolidation/0.4.0-master-candidate` branch:

- Added a user-facing **MyAI thinking** page under Settings.
- Added **Simple** and **Detailed** display modes. The selection is persisted locally in the existing state store.
- Simple mode gives a short plain-English explanation of the processing stages and whether relevant memories were found.
- Detailed mode displays the current activity, message being handled, retrieved memories, developing Personality context, evidence summary and uncertainty/limits.
- Added a structured `BrainThinkingSnapshot` model and Brain callback so the UI receives observable activity summaries during response preparation.
- The interface explicitly explains that it shows a user-facing process summary, not private hidden reasoning.
- Updated Brain and Memory interpretation instructions to permit imagined personal memories only when explicitly requested, with the mandatory label **IMAGINED MEMORY — FICTIONAL, NOT AN ACTUAL EVENT**. They must never be represented later as real-life events.
- Updated Memory screen wording to explain this distinction.

Validation status: source changes were fetched back from GitHub and key integration markers checked. Flutter formatting, Dart analysis, unit tests, Android build and Xperia L3 device testing have **not** been run. This remains candidate-branch work only; no master promotion has occurred.


## Follow-up Brain review (2026-12-12)

Further static review of the Brain and Thinking interface found and corrected:

- Thinking-interface listener failures are isolated from response generation; the latest snapshot remains readable and inference continues.
- Memory retrieval now includes up to four recent user messages, improving retrieval for short follow-up questions; a regression test covers this.
- The Brain grounding regression test still expected obsolete wording from the earlier prompt. Updated it to assert the current grounding rule and mandatory imagined-memory label.
- Retrieved Memory entries containing the exact imagined-memory label are now explicitly identified in the conversation prompt as fiction, not evidence of real user events. Added a regression test for this separation.
- Added a regression test confirming a failing Thinking listener does not interrupt a response or leave the Brain busy.

Static review observations still open:
- Retrieval remains deterministic lexical overlap, not semantic retrieval. It can miss relevant memories phrased with different vocabulary.
- The Brain now combines up to the four most recent user messages for retrieval, so short follow-up questions can use the preceding topic. This is covered by a new regression test, which remains unexecuted.
- Memory provenance and separate structured factual/imagined-memory storage remain unfinished at the BODY/database layer. Prompt-level labelling reduces confusion but is not a substitute for structured provenance.
- Thinking snapshots report observable stages and context; they are not a faithful trace of hidden model reasoning.
- No Flutter test, Dart analyzer, formatter, Android build or physical-device run has been performed. Added tests remain unexecuted.

Latest follow-up commits:
- Isolate Thinking UI listener failures: `30399712681b5ec36c86b5c908edb9e98528cbf3`
- Update grounding and add listener-failure test: `51df805bd85886b868d4a7956f5560d484d877f8`
- Classify retrieved imagined memories as fiction: `1a76fb9c1e593b99764de61cc4134cfe15db22af`
- Test imagined-memory retrieval separation: `acf9928084fc2422e5ffd3781797a8ac5f5ce4b7`

All work remains on the isolated candidate branch. No protected master or independent module master has been changed or promoted.

- Recent-context retrieval implementation: `718a446571b490bc33a6c12f9fdcb153787240a0`
- Follow-up retrieval regression test: `883a40462e53cfc78955a7adcecf4ab7afdd844e`


## Separate factual and imagined Memory stores (2026-12-12)

Implemented on the isolated candidate branch:
- Increased the local SQLite schema to version 3 and created a dedicated `imagined_memories` table.
- Added an upgrade migration that moves previously labelled imagined records out of `memories` into `imagined_memories`, preserving topic, content and timestamp, then removes migrated rows from the factual table.
- Implemented separate BODY persistence operations for loading, saving and deleting imagined memories.
- Added separate factual and imagined-memory sections in the Memory screen, with distinct save and delete actions.
- The chat Brain path continues to load only factual `memories`; imagined records are not passed into factual personal-history retrieval.
- Factual and imagined saves use different interpretation instructions, and imagined records receive the mandatory fiction label.

Validation still required:
- Run Dart formatter, Flutter analyzer, all Flutter tests and Android build.
- Test the v2-to-v3 migration against a copy of an existing database containing both labelled and ordinary memories.
- Confirm Memory screen behaviour and factual retrieval isolation on the Xperia L3.
- Source changes are candidate-only; no master promotion.


## Random fictional-memory sharing (2026-12-12)

- Added a Memory-screen button, `Share a random fictional memory`, which selects one record at random from the dedicated imagined-memory table.
- The selected story is posted into the user's chat as an assistant message and persisted in the conversation.
- The shared text explicitly states that it is fictional and did not happen in real life.
- The button is disabled when no imagined memories exist; the action also handles an empty store safely.
- This action shares existing fictional records only; it does not fabricate a new personal event at share time.
- Source-level fetch-back inspection performed. Flutter formatting, analysis, unit tests, Android build and device testing remain outstanding.

## Opt-in fictional-memory conversation offers (2026-12-12)

Implemented on the isolated candidate branch:
- Added a dedicated Settings page for controlling spontaneous fictional-memory offers.
- Added three persisted choices: Never, Occasionally (after every 5 successful user chats), and Often (after every 2 successful user chats). The default is Occasionally.
- When the selected interval is reached and at least one imagined memory exists, MyAI displays a small in-chat offer with Share one and Not now actions.
- MyAI does not automatically insert a story. The user must choose Share one.
- Sharing continues to select only from the separate imagined_memories store and labels the story as fictional and not a real event.
- Choosing Not now dismisses the offer. Changing the frequency clears any currently pending offer.
- No offer appears if the imagined-memory store is empty.

Validation: the source was updated on the candidate branch. Flutter formatting, Dart analysis, unit tests, Android build and Xperia L3 device testing have not been run. No protected master or independent module master was changed or promoted.

## Automatic fictional-memory conversation offers (2026-12-12)

Implemented on the isolated candidate branch:
- MyAI now automatically offers to share a saved imagined memory after every five successful user chats, provided the separate imagined-memory store contains at least one record.
- This is built-in behaviour, not a user setting; no frequency control or settings page is exposed.
- The offer appears in the chat with Share one and Not now actions. MyAI does not insert a story unless the user chooses Share one.
- Shared stories are selected only from the separate imagined-memory store and are explicitly labelled as fictional and not real events.
- Choosing Not now dismisses the current offer. The next offer is based on the next five-chat interval.

Validation: source updated on the candidate branch. Flutter formatting, Dart analysis, unit tests, Android build and Xperia L3 device testing have not been run. No protected master or independent module master was changed or promoted.

### Fictional-memory offer on/off control (2026-12-12)

- Added a Settings switch labelled **Fictional memory offers**.
- The switch controls whether MyAI automatically offers a saved fictional memory after every five successful chat replies; it does not change the cadence.
- Enabled by default for existing and new installs. The choice is persisted locally in the app database.
- Turning the switch off also dismisses any offer currently waiting in the chat. Turning it back on allows future scheduled offers.
- The user still chooses **Share one** or **Not now**; stories remain sourced only from the separate imagined-memory store and carry an explicit fiction disclaimer.
- Source commit: `81e8d0c6e7858095a820544ef9643dc97ab68fae`.
- Validation pending: Dart formatting, Flutter analysis, unit tests, Android build and Xperia L3 device testing have not been run.

## Stage 1 progress — A3 documentation correction and A4 visual review (2026-12-12)

### A3 — corrected integration documentation

**Complete.** Replaced the misleadingly named `MYAI_FOUNDATION_0.3.9_INTEGRATION.md` with `MYAI_FOUNDATION_0.4.0_INTEGRATION.md` on the isolated candidate branch.

The corrected document was checked against the actual candidate manifests and source:
- Foundation Android app: `0.4.0+3`.
- BODY source checkpoint: `0.3.8`.
- Integrated Dart Brain core: `0.0.1`; independent Brain source remains separately referenced.
- App dependency: local `myai_personality_generator` package version `0.0.1`; Personality 0.0.0 is retained only as a historical fallback and is not the app dependency.
- Clarified which ports/adapters and memory stores exist, and which parts of the composition root, provenance and experience-to-Memory path remain incomplete.
- Updated the feature summary for the current candidate and kept build/device validation explicitly pending.

Verification:
- New 0.4.0 document fetched back from GitHub and checked.
- Legacy 0.3.9-named document removed after the replacement was verified.
- Add-document commit: `88ab5fe4e9a538e0c1d383892f50ab91b6082349`.
- Remove-legacy-document commit: `a216462f1283fa73ac9b6d02377052412f1b554a`.

### A4 — source-level visual comparison

**Source-level review completed; rendered comparison still outstanding.**

Compared `phone_app/lib/main.dart` on:
- Approved 0.3.6 baseline: `beta/0.3.6-twenty-question-direct-apk`, commit `467fc3a9ec44af94bf45f0a877056eae22216779`.
- Current candidate: `consolidation/0.4.0-master-candidate`, source blob `11baf71ba023b8427c6965eb76507b1096a50572` at the time of review.

Preserved in the inspected source:
- Dark theme, background `#101923`, teal seed `#71C7B2`, input fill `#1B2936`.
- Main app bar structure, MyAI/SOUL title and Settings icon placement.
- Chat column and list padding, 92 px animated SoulLine, painter colour/stroke/wave formula.
- Chat status label, message alignment, bubble colours, corner radius, text size and width constraint.
- Composer row, text field, send control, voice control and safe-area padding.

Visible differences/additions confirmed in source:
- A new pre-orientation reflection screen.
- Orientation now has a curiosity follow-up stage and retry path.
- Settings now includes the Thinking interface and fictional-memory offer switch.
- Memory screen now separates factual and imagined memories, adds separate save actions and fictional-memory sharing.
- Chat can display a fictional-memory offer card.
- Thinking page added with Simple/Detailed display.
- About/profile wording and version labels updated for Foundation 0.4.0 and module versions.

**Important limitation:** This was a source-level comparison, not a rendered/pixel comparison. No matched screenshots or physical-device screenshots were available during this review. A4 must remain open until the 0.3.6 and 0.4.0 screens are captured at the same device resolution/scale and compared. The user's approved 0.3.6 visual baseline must not be changed to accommodate these new functions; any layout changes require explicit approval.

No Flutter formatter, analyzer, tests, Android build or Xperia L3 run was performed as part of this Stage 1 review. No protected master or independent Brain/Personality master was changed or promoted.

## Visual alignment and first automated validation attempt (2026-12-12)

### Interface alignment
- Used approved Foundation 0.3.6 source as the reference; no screenshot was required to continue source-level alignment.
- Kept the original chat app bar, theme colours, message bubble styling, SoulLine dimensions/animation, composer controls and safe-area padding.
- Moved the fictional-memory offer card into the scrollable chat content so it does not take a separate strip below the message list or displace the original composer.
- New Thinking, Memory and Settings features remain inside the app's existing navigation/settings structure.
- This is source-level alignment only. Without matched renders, pixel-perfect equivalence is not claimed.

### CI attempt and correction
- Android workflow was enabled for `consolidation/**`.
- First run: `49000763120`, candidate commit `e8568f322136c89941fd9f55e1bd272054701fc2`.
- `flutter pub get` succeeded.
- `flutter analyze` failed on three errors in `lib/brain/local_foundation_brain.dart`: the `ChatMessage` type was not imported. It also reported one redundant import in `main.dart` and non-blocking speech API deprecation infos.
- Corrected the Brain adapter to import `ChatMessage` from `llama_flutter_android` and removed the unused `chat_reply.dart` import.
- Removed the redundant `shared/module_data.dart` import from `main.dart`.
- Fix commits: `ca0d01b112bf2be1dfa094102f4ddb071ffa9bc3` and `35bbf6d8833e9bea8102b99750a0f4d6d65a4638`.
- The workflow has not yet produced a run for the corrected HEAD; therefore the fix is not yet confirmed by CI. Tests and Android APK build remain unverified.
- Next validation must rerun `flutter analyze`, `flutter test` and `flutter build apk --debug` on the corrected candidate before device installation.

## Memory provenance implementation progress (2026-12-12)

### A6 — preserve original source separately from Personality interpretation

**Implementation added; automated and migration validation pending.**

- Increased local SQLite schema from version 3 to version 4.
- Added `memory_provenance`, a separate table storing memory type, memory row ID, original raw source, Personality-interpreted content, source availability status and timestamp.
- Factual and imagined Memory writes now save the source and interpretation in one SQLite transaction alongside their respective Memory record.
- Deleting a factual or imagined Memory also deletes its matching provenance record in the same transaction.
- Added `BodyMemoryProvenance` and extended `BodyPersistencePort` with provenance save/load operations.
- Added a Memory detail action to inspect original source and Personality interpretation separately.
- Existing v3 records are migrated with `source_status = legacy_source_unavailable`; their raw source remains empty. MyAI explicitly reports that old source text was not retained and does not attempt to reconstruct it.
- Added `phone_app/test/memory_provenance_test.dart` for new-source separation and honest legacy-source status.

### Validation still required
- Check the latest CI run for Dart analysis, all Flutter tests and Android debug APK build.
- Test a copy of a real v3 database through the v4 migration, including factual and imagined records.
- Verify that new factual and imagined saves create matching provenance rows and deletion removes them.
- Inspect the provenance dialog and confirm factual Brain retrieval still receives only factual Memory content.
- No Xperia L3 test or master promotion has occurred.
