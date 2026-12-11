# MyAI – The Foundation 0.3.8_BODY

## Source and preservation
- Copied from the 0.3.7 development master at commit `8df5dd0aa23c256596a25b98aeadc911811c6099`.
- Work branch: `development/0.3.8-body`.
- The 0.3.7 branch and its release are not modified.
- The approved 0.3.7 visual layer is the reference. No redesign, layout change, colour change, or control rearrangement is authorised.

## Module ownership
The BODY is the presentation and interaction shell: screens, navigation, visual styling, input controls, progress indicators, chat rendering, and voice interaction presentation.

The BODY must connect to two separately maintained modules:
1. **Brain** — language-model lifecycle, inference, conversation understanding, memory retrieval/association, and generated replies.
2. **Personality Generator** — pre-orientation reflection, orientation question data, interpretation of answers, starting personality profile, and ongoing profile development.

The BODY may display information returned by those modules, but must not contain their implementation or duplicate their internal state.

## Integration contract
The first stable contracts are in `lib/body/body_ports.dart`:
- `BrainPort`
- `PersonalityGeneratorPort`
- `BodyPersistencePort`
- `BodySpeechPort`
- `FoundationBodyModules`

The complete app will inject independent module implementations through `FoundationBodyModules`. This keeps the modules replaceable and independently testable.

## Current build status
This is the first structural BODY checkpoint. The branch is based on the exact 0.3.7 commit and establishes the module boundary. The existing 0.3.7 interface source is retained as the visual reference while the engine/profile logic is extracted behind these ports in the next refactor step. It is not yet an accepted, fully separated BODY release.
