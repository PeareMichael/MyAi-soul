# MyAI – The Foundation · Android beta 0.3.5

This is the full local-first Android app, not a reduced demo.

## Included features

- Exactly five open-ended orientation questions covering kindness, trust, curiosity, evidence and growth.
- A tentative starting personality profile formed from the five saved answers.
- Ongoing personality-profile reflection every five user turns, using orientation answers, recent conversation, saved memories and the previous profile.
- Persistent conversation history in private SQLite storage.
- User-controlled memories, including viewing and deleting saved entries.
- Simple voice-first conversation screen with a resonant animated line.
- British-English speech recognition and spoken replies using Android speech services.
- One randomly selected UK-English text-to-speech voice saved on first launch and reused on later launches. If voice selection is unavailable, Android's en-GB default is retained.
- Local SmolLM2 360M Instruct Q4_K_M GGUF inference through llama.cpp.
- No hosted AI fallback, API key, subscription or daily provider quota.
- Local technical diagnostics and a shareable report that excludes chat text, orientation answers and memory contents.

## Target device

Initial target: Sony Xperia L3 (I3312), Android 8.1 / API 26, 3 GB RAM. The app uses CPU inference with two threads and a 1,024-token context as a conservative starting point.

## First launch

1. Install the APK.
2. Connect to Wi-Fi and download the approximately 271 MB model from Hugging Face inside the app.
3. Complete the five orientation questions.
4. Start chatting. Text inference runs locally after the model is downloaded.

The model is not bundled in the APK. Its download is separate from installing the app. The compact model may respond slowly or less accurately than larger models, and successful loading must be confirmed on the actual handset.

Speech recognition availability and offline capability depend on Android's installed speech services and language packs. Microphone access begins only when the user taps Speak.

## Privacy

Orientation answers, chat history, memories, the developing profile, selected TTS voice and diagnostics are stored in the app's private local database. This app does not automatically upload conversation or memory data and does not silently switch to a cloud model.

## Build and test

GitHub Actions runs Flutter dependency resolution, static analysis, Flutter tests and a debug APK build. The APK is an installable test build, not a Play Store release. CI success cannot prove performance on the physical Xperia L3; real-device checks remain necessary for model loading, speech services, offline operation, persistence and memory pressure.

## Version preservation

Earlier beta branches remain separate checkpoints. This branch is 0.3.5 and is based on the preserved 0.3.4 five-question version.
