# MyAI – The Foundation

**Canonical starting point: Android Foundation 0.3.6.** The approved 0.3.6 application is the project's new core baseline. Future work must extend it without changing its approved appearance unless the user explicitly authorizes a design change.

## Android app

The native Flutter Android application is in `phone_app/`.

- Local language model: SmolLM2 360M Instruct, Q4_K_M GGUF.
- The model is downloaded once to private app storage and runs locally through llama.cpp.
- Twenty-question orientation creates a tentative starting personality profile.
- Personality development continues during later conversations and is periodically refreshed using orientation answers, saved memories, and recent chat.
- SQLite stores orientation answers, conversation, memories, profile state, and diagnostics locally.
- Voice input and speech output use Android/device services.
- The main chat screen keeps the Send and Speak controls simple.
- Settings include Memories, Developing mind, Diagnostics, and About.

The small local model is intended to make on-device operation more practical on modest Android hardware. Its response quality and speed are limited by its size and the phone's capabilities. The model weights are downloaded during first setup, so internet access is needed for that initial download; inference can then run locally.

## Build and installation

The GitHub Actions workflow is `.github/workflows/build-local-phone-beta.yml`. It resolves Flutter packages, runs Dart analysis and Flutter tests, generates Android project files, and builds a debug APK.

When a build is verified and published, the intended delivery is a direct APK asset in a GitHub Release so it can be opened in Firefox and installed on Android. The Actions artifact is retained as a secondary build record.

**Release status:** 0.3.6 source corrections are committed, but a successful post-fix Android build and direct APK publication still need verification. Do not treat the APK as ready until the workflow and release asset have been checked.

## Version history and preservation

Earlier work remains preserved in separate branches, including the 0.3 engine experiments, Android build, diagnostics, voice interface, Soul line, and 0.3.5 Foundation fallback. See `MILESTONES/0.3.6-FOUNDATION-CORE.md` for the consolidated lineage and requirements.

- New starting point: `milestone/0.3.6-foundation-core`
- Previous 0.3.5 fallback: `beta/0.3.5-full-foundation`
- 0.3.6 development history: `beta/0.3.6-twenty-question-direct-apk`

Never overwrite an accepted version. Create a separate development branch, test each change, assign a new version to accepted milestones, and retain a working fallback.

## Privacy

Conversation, orientation answers, saved memories, profile state, and diagnostic events are stored locally by the Android app. Diagnostics are not automatically uploaded. The shareable diagnostic report is designed to exclude the content of conversations, orientation answers, and saved memories.
