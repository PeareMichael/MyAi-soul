# MyAI Soul 0.0.1 — Resonant Line

A minimal voice-led local prototype: one animated line, one prompt and one response field.

## Requirements
- Python 3.10+
- For genuine AI responses: a compatible local GGUF instruction model and llama-cpp-python.

## Start
```bash
python -m venv .venv
pip install -e .
python -m soul.web
```
Open http://127.0.0.1:8765 on the same device.

For real local model responses:
```bash
pip install -e ".[local]"
python -m soul.web --model /absolute/path/to/model.gguf
```
Without --model, the app deliberately labels itself DEMO MODE; it does not pretend to provide real AI conversation. The browser uses its available English speech voice. The animated line responds to speech-synthesis events; it is not an audio waveform.

## Data and safety
Orientation answers, profile, memories and conversation are stored in ~/.myai-soul/ by default. The server binds to 127.0.0.1 only. There is no hosted API or automatic upload.

## Phone note
This is the complete Python/web source package, not an Android APK. It can be run locally in an Android Python environment, but is not yet a one-tap Android installer. Device-specific model performance and speech behaviour must be tested on the handset.
