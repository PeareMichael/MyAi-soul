# MyAI – The Foundation | Soul 0.0

**Soul 0.0 is the standalone mind core.** It deliberately has no Android interface, face, voice, or body. Those belong to later layers and must not be mixed into this repository's first milestone.

This first implementation provides:
- A language-model adapter (local GGUF through optional `llama-cpp-python`).
- A 10-question open-ended orientation.
- An orientation-derived personality foundation, stored separately from memories.
- Persistent, source-preserving memories and conversation history.
- A conversation pipeline that retrieves relevant memories and uses the personality profile.
- A deterministic fallback so the project can be run and tested before a model is installed.

## Quick start

Requires Python 3.10+.

```bash
python -m venv .venv
# Windows: .venv\Scripts\activate
# macOS/Linux: source .venv/bin/activate
pip install -e .
python -m soul
```

To enable a local GGUF model:

```bash
pip install -e ".[local]"
python -m soul --model /absolute/path/to/model.gguf
```

The model is loaded locally. No API key, paid API, or cloud inference is used. The GGUF model is not bundled in this repository.

## Data and privacy

By default, Soul writes its JSON state to `~/.myai-soul/`. Override this with `--data-dir`. Keep this directory private; it contains personal orientation answers, memories, and conversations.

## Current milestone and honest limits

This is a working **core prototype**, not a finished autonomous mind and not proof of consciousness. The fallback engine is for wiring and tests only; meaningful open-ended conversation requires a compatible local instruction model. Model performance depends on the machine and selected GGUF. Orientation profile generation is model-assisted and should be reviewed as an interpretation, never treated as an objective diagnosis.

## Project structure

- `soul/`: runnable core package.
- `tests/`: automated tests.
- `docs/ARCHITECTURE.md`: system boundaries and next milestones.

## Version preservation

Every significant milestone gets a new version/tag and an archived release. Do not overwrite previous releases. Soul 0.0 is the first standalone core milestone.
