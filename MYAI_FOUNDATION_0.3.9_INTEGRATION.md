# MyAI – The Foundation 0.3.9 integration

This is an isolated integration build based on the protected Foundation 0.3.8 BODY branch.

## Integrated components

- Foundation BODY: `development/0.3.8-body`
- Brain source master: `PeareMichael/MyAi-SoulCore-BETA`, branch `master-copy-2026-12-11`, package baseline 0.0.1
- Personality source master: `personality/master-0.0.0`, package version 0.0.0

The original masters are not modified by this integration branch.

## Runtime design

The Android app remains Flutter/Dart. The Brain's Python reference implementation is not embedded as a Python runtime in Android. Its responsibilities are adapted into the native Dart Brain module and use the Foundation's existing on-device llama.cpp inference runtime.

- BODY owns the existing Foundation interface, app lifecycle, local model runtime, local database, voice and display.
- Brain owns lexical memory retrieval, context assembly, and experience hand-off.
- Personality owns the immutable initial source and the ongoing interpretation stage.
- Memory is committed only after Personality interpretation. The stored record retains the original supplied information alongside the interpretation.
- Every fifth user turn triggers an experience interpretation refresh; the immutable 41-answer source remains available as evidence.

## Initial orientation

The existing Foundation preliminary reflection and 20 original orientation questions are retained. Each orientation answer leads to one model-generated curiosity follow-up, producing the Personality master contract of 41 answered Q&A pairs:

1 preliminary reflection + 20 orientation answers + 20 curiosity follow-up answers.

The session and any pending curiosity question are persisted locally so the process can resume after an app restart. The generated starting core is stored separately from the original source JSON.

## Preservation

- The approved Foundation UI layout is retained.
- Existing Foundation BODY, Brain master and Personality master branches are not overwritten.
- Existing local orientation answers are migrated into the new resumable session; the app then collects the missing curiosity follow-ups.
- This integration branch is a working candidate, not a replacement master until tested and accepted.

## Validation

The Android workflow runs Flutter package resolution, static analysis, tests, and a debug APK build. A release APK is only considered ready when that workflow completes successfully.
