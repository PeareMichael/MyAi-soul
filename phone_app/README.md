# MyAI – The Foundation 0.3.1 local Android beta

This branch replaces hosted inference with a real llama.cpp model running on the Android phone.

## Target phone

The initial target is the Sony Xperia L3 (Android 8.1, 3 GB RAM, MediaTek MT6762). The app uses the Android API 26-compatible `llama_flutter_android` plugin and CPU inference. The phone's available memory varies, so successful loading and acceptable speed must be confirmed on the physical handset.

## Free local model

- SmolLM2 360M Instruct, Q4_K_M GGUF (approximately 271 MB).
- Downloaded once from Hugging Face when the user taps Download.
- No hosted inference, API key, subscription, account, daily quota or paid fallback.
- Chat works offline after the model is downloaded.
- Model is intentionally small; response quality is limited compared with a large cloud model.

The app uses a 1,024-token context and two CPU threads as a conservative starting configuration. If the device cannot load the model, the app reports the error and does not silently switch to a remote service.

## Personal data

Orientation answers, memories, personality profile and chat history are stored in the app's private SQLite database. They are not uploaded by this app.

## Personality development

The twenty open-ended orientation answers create a tentative starting profile. Existing answers from earlier betas are retained and orientation continues from the next unanswered question. The profile is refreshed every five user messages using orientation answers, recent conversations, saved memories and the previous profile. It remains revisable rather than fixed.

## Build

The GitHub Actions workflow resolves Flutter dependencies, runs static analysis and tests, generates the Android project wrapper, and builds a debug APK. The APK is published as a short-lived Actions artifact for testing. This is not accepted as a release until it is installed and tested on the actual Xperia L3.

## Important test limitation

GitHub-hosted CI cannot prove that the model loads or performs well on the Xperia L3. Real-device checks are required for first model download, model loading, ten-question orientation, offline chat, persistence after force-close/reopen, memory updates, thermal behaviour and memory pressure.


## 0.3.1 text-chat and orientation continuity fix

This build is generated from the final 0.3.1 beta commit.

- Ordinary greetings are answered directly so a basic "hello" cannot be blocked by a small-model refusal.
- If the local model produces a generic refusal for an ordinary chat turn, MyAI retries once with the same conversation and a clearer benign-chat instruction.
- The existing SQLite database name and Android application identity are unchanged. Existing orientation answers, personality profile, memories and chat history remain on the device and are reused after updating.
- If all ten orientation answers exist but the saved profile is missing, the app rebuilds the profile from those saved answers; it does not ask the orientation questions again.


## 0.3.2 diagnostics beta

- Adds a Diagnostics tab with model state, orientation progress, stored message count and recent technical events.
- Records app startup, model download/load, orientation save, and chat success/failure events locally.
- Copy diagnostic report creates a user-controlled text report for sharing with ChatGPT. It contains technical event details and counts, but excludes chat contents, orientation answers and memory contents.
- Nothing is sent automatically; diagnostics remain on the phone unless you choose to copy and share the report.
- The SQLite database is upgraded in place, preserving existing app data. If you choose to repeat orientation, use the app's existing saved progress; the beta does not automatically erase it.


## 0.3.3 simple voice interface

- Main screen focuses on the conversation, with a message field, Send button and Speak button. Other features are grouped under the settings icon.
- Speak starts Android speech recognition in British English. MyAI processes the recognized words locally and reads its response aloud using Android text-to-speech.
- Speech recognition and spoken output use the phone's installed Android speech services; availability and offline recognition depend on the device and installed language services.
- Microphone permission is requested by Android when Speak is first used. Speech input is not activated until the user taps Speak.
- Voice start/stop, recognition failures and speech output failures are logged locally as diagnostics. Speech transcripts and conversation text are not included in the diagnostic report.
- Settings contains Memories, Developing mind and Diagnostics.


## Orientation continuity

The orientation contains twenty questions. When updating from an earlier beta with ten saved answers, the app retains those answers and continues at question eleven rather than repeating them. The profile is rebuilt after all twenty answers have been completed.


## 0.3.5 twenty-question orientation continuity correction

- Restores the full twenty open-ended orientation questions. The 0.3.4 voice-interface branch had shortened the list to five; this correction restores the original nineteen-question set and adds a twentieth question about ongoing curiosity and development.
- Existing SQLite orientation answers, chat history, memories and personality profile remain in the same database. The app continues from the number of answers already saved, rather than restarting orientation.
- Updates progress and diagnostics to report twenty questions, and the Flutter test now asserts all twenty questions are present.
- Keeps the 0.3.4 voice input, spoken replies, animated line, diagnostics and voice selection changes.
- Requires a fresh install/update test on the Sony Xperia L3; CI success alone cannot verify model loading or speech-service availability on the handset.
