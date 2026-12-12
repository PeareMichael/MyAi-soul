# MyAI – The Foundation 0.4.0 consolidation status

## Candidate
- Candidate branch: `consolidation/0.4.0-master-candidate`
- Starting source: `integration/0.4.0-foundation`
- Target: Foundation 0.4.0, pending verification and user acceptance.
- This is a protected working candidate, not the promoted master.

## Agreed target versions
- Foundation: 0.4.0
- BODY: 0.3.8
- Brain: 0.0.0 (user-specified target)
- Personality Generator: 0.0.1 (user-designated new Personality master)

## Verified source findings
- The integration source branch exists: `integration/0.4.0-foundation`.
- BODY source branch exists: `development/0.3.8-body`.
- Personality source branch exists: `personality/development-0.0.1`.
- The integration candidate contains the BODY ports, Brain integration port/core, Personality Generator 0.0.1 package, Flutter application and integration tests.
- The candidate's Android package version is `0.4.0+3`.
- The integration manifest says the Personality 0.0.1 package is loaded from `../personality_generator_0_0_1`.

## Blocking discrepancies and unfinished verification
1. The checked-out independent Brain master repository, `PeareMichael/MyAi-SoulCore-BETA`, currently declares package version `0.0.1` on both `main` and `master-copy-2026-12-11`. The 0.4.0 integration code also declares `FoundationBrainCore.version = '0.0.1'`. This does not match the agreed Brain 0.0.0 target. Do not silently relabel or overwrite the independent Brain master.
2. Personality 0.0.1 is currently on `personality/development-0.0.1`; its README calls it a development version and says Personality 0.0.0 remains the protected master. The user has since designated 0.0.1 as the new master. Promote it only after its tests and master-copy preservation are verified.
3. The integration manifest itself records unfinished BODY dependency injection, missing separate raw-source provenance on the Memory save path, and an incomplete conversation experience-to-Memory commit path.
4. The exact 0.4.0 commit's CI/workflow evidence and Android artifact have not yet been verified.
5. Visual equivalence against the protected Foundation 0.3.6 baseline and physical-device testing remain outstanding.

## Preservation rules
- Do not change Foundation 0.3.6, 0.3.7, 0.3.9, BODY 0.3.8, or the independent Brain/Personality source branches while building this candidate.
- Do not move the default branch or promote 0.4.0 until all blocking checks pass and the user accepts the candidate.
