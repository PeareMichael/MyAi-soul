# A20 — Voice-to-Voice Synchronisation and Accuracy

Status: approved requirement; implementation not started.
Priority: high.
Target: Foundation 0.4.x candidate.
Preservation: keep the approved 0.3.6 visual/layout baseline unchanged unless explicitly approved. Preserve the UK English voice-selection rule. Keep the feature usable on the target Android device without paid services or unnecessary network dependence.

## Goal

Make spoken conversations feel coherent and reliable by improving the alignment and accuracy of speech input, visible transcription, voice output, and the visual feedback that represents listening and speaking.

## Scope

1. Speech recognition accuracy: evaluate recognition of ordinary UK English speech, accents, pronunciation, conversational phrasing, pauses, and common recognition errors.
2. Input transcript synchronisation: ensure displayed text reflects the recognised speech, with clear handling of interim versus final transcription and corrections.
3. Listening visualisation: ensure the visual state and activity accurately reflect microphone/listening state, input level where available, and transitions such as silence, pause, timeout, and stop.
4. Response timing: reduce avoidable delay between end-of-speech detection, final transcript, response generation, and playback.
5. Output synchronisation: ensure spoken playback corresponds to the final displayed response; prevent stale, duplicated, truncated, or out-of-order speech.
6. Speaking visualisation: synchronise speaking state and visual activity with actual audio playback, including start, pause, interruption, completion, and errors. Do not animate as if speech is playing when it is not.
7. Conversation control: test interruption/barge-in, user speaking during playback, pauses, silence, cancellation, repeated input, and recovery after audio errors.
8. Device performance: measure latency, CPU/memory pressure, audio stability, and responsiveness on the Sony Xperia L3 (Android 8.1 / API 27; 3 GB RAM).

## Behaviour and accuracy rules

- Treat the final recognised transcript as the authoritative text sent into the conversation; interim text must be visibly provisional.
- Do not silently rewrite what the user said. If recognition confidence is low or the transcript is materially uncertain, use a clear retry/clarification path.
- The text response and spoken response must share the same final response content unless a documented speech-safe formatting transformation is applied.
- Keep audio capture, recognition, synthesis/playback, and UI visualisation states explicit and separately observable.
- Use timestamps/state transitions or equivalent instrumentation to diagnose drift rather than relying only on subjective impressions.
- Handle permission denial, unavailable audio devices, timeouts, lifecycle changes, and recoverable failures without deadlocks or stuck visual states.
- Keep the existing interface appearance intact; improve synchronisation and behaviour rather than redesigning the UI.

## Required acceptance tests

- Compare spoken input with final transcript across representative UK English speech, varied pace, pauses, and accents available for testing.
- Verify interim transcript updates do not trigger duplicate messages and final transcript is committed once.
- Verify listening visualisation starts/stops with actual capture state and does not remain active after cancellation, timeout, permission loss, or lifecycle interruption.
- Verify playback text matches the final response and no stale/duplicate audio is played.
- Verify speaking visualisation tracks actual playback start/end and handles pause, interruption, buffering, and errors.
- Verify barge-in and turn-taking: user can interrupt playback and the system returns to the correct listening state.
- Measure end-of-speech-to-response and playback-start latency; record baselines and regressions.
- Verify restart/recovery, repeated turns, offline/local operation where supported, and stability on the target Xperia device.
- Verify the 0.3.6 visual baseline remains unchanged.

## Dependencies and implementation sequence

Depends on A5 (BODY composition and lifecycle ownership), A8 (voice pipeline/selection integration where applicable), A10 (grounding and recovery tests), and A12 (end-to-end MINDMAP validation).
Inspect the existing speech interfaces and platform implementation first. Add state/timing instrumentation, then fix transcript/audio/visual state alignment, then add automated tests and device measurements. Do not replace the speech stack or add paid services without explicit approval.

## Estimate

Large (L), initially 1–3 days, plus device testing; refine after inspecting the current voice pipeline and measuring baseline behaviour.
