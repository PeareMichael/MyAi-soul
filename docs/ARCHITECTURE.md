# Soul 0.0 architecture

## Boundary

Soul 0.0 is the standalone mind core only. No Android UI, face, voice, or body is included. Those are later integrations.

## Layers

1. **Language engine** — `LanguageModel` interface; optional local GGUF via llama.cpp. The demo fallback only proves wiring and must never be described as genuine AI conversation.
2. **Orientation** — ten open-ended answers. Original user wording is persisted.
3. **Personality foundation** — one model-assisted interpretation of all ten answers. It remains separate from memories. The profile is a tentative behavioural guide, not a score or diagnosis.
4. **Memory** — user-provided items with source and timestamp. Retrieval is lexical in this first milestone; later work can add embeddings without changing the record format.
5. **Conversation** — combines the profile, retrieved memories, and recent turns; saves each exchange.

## Data files

- `orientation.json`: original answers.
- `personality.json`: derived profile and source question keys.
- `memories.json`: user-provided memories.
- `conversation.json`: conversation turns.

Writes use a temporary file and atomic replacement. The data directory is local and should be treated as private.

## Known limitations

- No model weights are included. A compatible GGUF instruction model must be supplied by the operator.
- The local inference adapter is optional and hardware-dependent.
- Retrieval is keyword overlap, not semantic search.
- There is no claim of consciousness, independent agency, or human emotion.
- The initial personality is created from orientation only. Adding memories never mutates it.

## Next engineering milestones

1. Select and test a specific GGUF model on the target computer; record its licence, quantisation, memory footprint, latency, and quality.
2. Add robust model-specific chat templates and bounded context management.
3. Add semantic memory retrieval with source references and contradiction handling.
4. Add profile validation and a transparent profile-inspection/export command.
5. Add a repeatable evaluation suite: orientation differentiation, unsupported-memory questions, prompt-injection resistance, persistence, and regression tests.
6. Package the core as a stable service/API before any presentation layer is built.
