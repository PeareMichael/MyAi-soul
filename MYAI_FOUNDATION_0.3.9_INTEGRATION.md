# MyAI – The Foundation 0.4.0 integration (Personality Generator 0.0.1)

This is the later isolated integration candidate based on the protected Foundation 0.3.8 BODY work. It is not a promoted master.

## Exact source and package versions

- Foundation app package: `0.4.0+3` (`phone_app/pubspec.yaml`).
- Personality package: `myai_personality_generator`, loaded from the local path `../personality_generator_0_0_1`.
- Personality source/development branch: `personality/development-0.0.1`.
- Personality 0.0.0 master: `personality/master-0.0.0` remains a separate protected historical master; it is **not** the package dependency used by this corrected candidate.
- Brain source reference: `PeareMichael/MyAi-SoulCore-BETA`, branch `master-copy-2026-12-11`, baseline 0.0.1.
- Foundation BODY source: `development/0.3.8-body`.

The local package dependency is the authoritative runtime dependency for this candidate. Do not describe this corrected branch as depending on Personality 0.0.0.

## Runtime design and intended module boundaries

The Android app remains Flutter/Dart. The Brain's Python reference implementation is not embedded as a Python in-app runtime; its responsibilities are adapted into the native Dart Brain module and use the Foundation's on-device llama.cpp inference runtime.

- BODY owns interface, app lifecycle, input/output, speech and module coordination.
- Brain owns context assembly, retrieval and experience hand-off.
- Personality Generator 0.0.1 owns the immutable orientation source, curiosity follow-ups and interpretation/profile-building responsibilities.
- Memory should commit a Personality-interpreted record while retaining original source evidence and provenance separately.

**Implementation qualification:** This document describes the intended architecture, not proof that every boundary is fully wired. In the inspected 0.4.0 code, BODY dependency injection remains incomplete; the memory save path stores interpreted text without retaining the original supplied text as a separate source field; and the conversation experience-to-Memory commit path remains incomplete. These are tracked Foundation development tasks, not completed claims.

## Orientation contract

The Personality Generator 0.0.1 source contract is 41 Q&A pairs:

1 preliminary reflection + 20 original orientation answers + 20 curiosity follow-up answers.

Each curiosity follow-up is associated with its corresponding original orientation answer. Session state and pending curiosity questions are designed to persist across app restarts. The generated starting profile is stored separately from the immutable source.

The approved preliminary reflection is the user's sea-of-code/box question, as implemented in the Foundation app. Do not replace it with the package's generic default question.

## Preservation

- The approved Foundation 0.3.6 visual/layout baseline remains protected.
- Foundation 0.3.7 and the separate Brain and Personality masters remain independently versioned.
- This integration branch is an isolated candidate and must not overwrite or promote any protected master.
- UI equivalence, physical-device operation and complete MINDMAP behaviour require separate validation.

## Validation status

Automated CI evidence must be associated with the exact commit under test. A successful debug APK build does not prove physical-device performance or full architecture completion. Record the workflow run, commit and artifact separately when validated.
