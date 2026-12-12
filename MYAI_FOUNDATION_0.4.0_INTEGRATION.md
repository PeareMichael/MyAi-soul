# MyAI – The Foundation 0.4.0 integration

> This document describes the isolated Foundation 0.4.0 candidate. It supersedes the legacy file previously named `MYAI_FOUNDATION_0.3.9_INTEGRATION.md`. It is not a promoted or accepted master.

## Exact versions and source references

| Component | Version | Candidate source / role |
|---|---:|---|
| Foundation Android app | 0.4.0+3 | `phone_app/pubspec.yaml` on `consolidation/0.4.0-master-candidate` |
| BODY | 0.3.8 | Source checkpoint: `development/0.3.8-body`; candidate includes BODY ports and partial adapters |
| Brain | 0.0.1 | Independent source reference: `PeareMichael/MyAi-SoulCore-BETA`, branch `master-copy-2026-12-11`; integrated native Dart core also declares 0.0.1 |
| Personality Generator | 0.0.1 | Local package `personality_generator_0_0_1`, declared by the app as a path dependency; source reference `personality/development-0.0.1` |
| Historical Personality fallback | 0.0.0 | Kept separately in `personality_master_0_0_0`; not the app's current package dependency |

The app manifest declares:
`myai_personality_generator: path: ../personality_generator_0_0_1`.
The local package manifest declares version `0.0.1`. The integrated Dart Brain core declares `FoundationBrainCore.version = '0.0.1'`. Do not describe this candidate as using Personality 0.0.0 or Brain 0.0.0.

The user's approved Personality Generator version is 0.0.1. The 0.0.0 copy remains a historical fallback. Keep independent module masters and the Foundation integration copy separately versioned; integration work must not silently overwrite their source branches.

## Runtime and module boundaries

The Android app is Flutter/Dart. The standalone Brain Python implementation is a separate reference/master; it is not embedded as a Python runtime in the Android app. The Android app uses its native llama.cpp-based model runtime, with the Dart Brain module coordinating context and retrieval.

Intended ownership:
- **BODY:** presentation, navigation, interaction, speech and composition of injected module interfaces.
- **Brain:** context assembly, retrieval, grounding and preparation of experience records.
- **Personality Generator:** immutable orientation source, preliminary reflection, curiosity follow-ups, interpretation and evolving profile.
- **Memory:** stores Personality-processed records; source evidence and provenance must remain traceable rather than being lost.

### Implemented in the 0.4.0 candidate

- The app package is version 0.4.0+3 and uses the local Personality Generator 0.0.1 package.
- BODY contracts exist for Brain, Personality, persistence and speech in `phone_app/lib/body/body_ports.dart`.
- Local persistence is adapted to `BodyPersistencePort`; Android speech is adapted to `BodySpeechPort`.
- `LocalFoundationBrain` implements the Brain port and is wired into the chat response path. It uses an injected model-generation callback.
- The integrated Dart Brain core declares version 0.0.1 and provides lexical memory retrieval and prompt construction.
- The Thinking interface displays observable processing summaries in Simple and Detailed modes. It does not expose private hidden reasoning.
- The local SQLite schema is version 3 and has separate factual `memories` and `imagined_memories` tables. The chat Brain path loads factual memories only.
- Memory save actions ask for Personality interpretation before committing the processed record. Imagined records are explicitly labelled and stored separately.
- Conversation refresh currently runs after each fifth successful user turn: Brain prepares an experience summary, the model interprets it, and the Personality Generator builder uses that interpretation with retrieved factual memories to refresh the developing profile.
- The Memory screen supports sharing an existing fictional memory, and chat can offer one periodically when the user has enabled that feature.

### Still incomplete or awaiting validation

- BODY dependency injection is partial. The app has persistence and speech adapters and a BrainPort implementation, but the full `FoundationBodyModules` composition root is not yet used to assemble Brain, Personality, persistence and speech together.
- The `PersonalityGeneratorPort` contract exists, but the current app flow still calls the Personality Generator builder/session directly rather than injecting a complete runtime implementation through that port.
- The Memory save path commits the Personality-processed record, but does not yet preserve the original supplied text as a separate linked source-evidence record. This is the remaining provenance task.
- The conversation experience is interpreted and used to refresh the developing profile, but is not yet committed as a separately traceable Experience record in Memory. The full experience-to-Memory loop is therefore incomplete.
- Retrieval is deterministic lexical overlap, not semantic retrieval; relevant memories can be missed when wording differs.
- Source-level implementation is not proof of a passing build. Flutter formatting, Dart analysis, Flutter tests, Android APK build and physical-device validation must be run and recorded against the exact candidate commit.

## Orientation contract

Personality Generator 0.0.1 uses 41 answer records:
1 preliminary reflection + 20 original orientation answers + 20 curiosity follow-up answers.

Each curiosity follow-up is associated with its original orientation answer. Session state and pending questions are persisted. The generated starting profile is stored separately from the immutable source.

The approved preliminary reflection is the user's sea-of-code/box question as implemented in the Foundation app. Do not replace it with the package's generic default question.

## Preservation and release rules

- Foundation 0.3.6 remains the approved visual/layout baseline.
- Foundation 0.3.7, BODY 0.3.8, Brain 0.0.1 and Personality 0.0.1 retain their separate version history and fallbacks.
- This 0.4.0 branch is an isolated candidate. Do not move the default branch or promote any master until required checks pass and the user explicitly accepts it.
- Do not claim visual equivalence until matched rendered screenshots or physical-device comparison have been reviewed.
- A successful CI run or APK build does not prove physical-device performance or full MINDMAP completion.

## Validation record

For every validation result, record the exact commit, workflow/run identifier, test scope and artifact. At the time of this document correction, the new candidate-side Flutter/Dart changes described above have not yet been verified by a complete formatter, analyzer, Flutter test suite, Android build and Xperia L3 device run.
