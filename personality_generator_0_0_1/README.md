# Personality Generator 0.0.1

A separate development version of MyAI's Personality module. The protected
Personality 0.0.0 master remains unchanged.

## Design

- Keeps the preliminary reflection, 20 orientation answers and 20 curiosity
  follow-ups as an immutable, resumable 41-pair source record.
- Uses the host application's local language model for initial interpretation,
  ongoing personality development and pre-memory interpretation.
- Keeps the evolving profile separate from the original source answers.
- Accepts Brain-retrieved experience and relevant memories for reinterpretation.
- Does not include a model runtime, Flutter dependency or network service.
- Prompts require uncertainty, evidence/hypothesis separation and prohibit
  claims of human consciousness or feelings.

## Testing

Run `dart pub get` and `dart test` from this directory.
