# MyAI – Master Personality 0.0.0

This is a standalone, integration-ready Dart module for the initial personality foundation. It is deliberately kept separate from the Android application and does not change the protected 0.3.6 UI or any application branch.

## What it owns

Master Personality 0.0.0 is built from one unified source set of exactly 41 answered Q&A pairs:

1. One preliminary reflection answer.
2. Twenty original orientation answers.
3. Twenty MyAI-generated curiosity follow-up answers, with each follow-up linked to the orientation answer that inspired it.

All 41 pairs are retained as original source data. The generated personality core is a separate derived artifact; it never replaces the source record. Future personality versions can revisit this source and add later interaction evidence without mutating the 0.0.0 record.

## Orientation session

The package includes a resumable session controller for the complete sequence. It enforces the preliminary reflection first, then alternates each original orientation answer with one locally generated curiosity question and its answer. The pending curiosity question is serialized before display, so the host app can restore the exact step after an app restart. The personality stage is unavailable until all 41 answers are complete.

## Integration boundary

The package has no Flutter, database, or model-runtime dependency. The host app supplies the answers, persists the JSON source record, calls its local model with `buildInitialCorePrompt`, and stores the generated core separately.

Suggested persistent keys:

- `personality_source_data_0_0_0` — immutable original source JSON.
- `personality_core_0_0_0` — generated starting personality core.
- `master_personality_version` — active master version identifier.

Do not create the initial core until the source constructor accepts the complete 41-answer record. Keep later learning in separate evolving records; do not rewrite the original source.

## Use from the Android app later

Add a local path dependency to `phone_app/pubspec.yaml` when integration is approved:

```yaml
dependencies:
  myai_master_personality:
    path: ../personality_master_0_0_0
```

Then import `package:myai_master_personality/myai_master_personality.dart`.

## Validation

Run from this directory:

```sh
dart pub get
dart analyze
dart test
```

This module is not yet integrated into the Android app and does not generate an APK by itself.
