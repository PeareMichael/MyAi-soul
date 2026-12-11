# MyAI – The Foundation | Soul 0.02 Beta

**Soul 0.02 replaces the demonstration responder with a real language-engine connection.** The phone-friendly web beta now uses Ollama by default or a local GGUF model. There are no simulated replies: if the engine is missing or offline, MyAI reports that clearly.

## Start the language engine (recommended: Ollama)

1. Install Ollama on the computer that will run MyAI: https://ollama.com/
2. Download a model in the Ollama app or run:

```bash
ollama pull llama3.2:3b
```

3. Start the MyAI beta:

```bash
python -m venv .venv
# Windows: .venv\\Scripts\\activate
# macOS/Linux: source .venv/bin/activate
pip install -e ".[web,test]"
python -m soul.webapp
```

Ollama is selected by default and is expected at `http://127.0.0.1:11434`. To use a different installed model, set `MYAI_OLLAMA_MODEL`. To use a different Ollama server, set `MYAI_OLLAMA_URL`.

## Alternative: run a GGUF model inside MyAI

Install the optional local backend and set the model path:

```bash
pip install -e ".[web,local,test]"
```

Set `MYAI_PROVIDER=gguf` and `MYAI_MODEL_PATH` to the absolute path of a compatible GGUF instruction model before launching the app. The model weights are not bundled; hardware requirements depend on model size and quantization.

## Open the phone beta

On the computer, open http://127.0.0.1:8000. To use Android on the same trusted Wi-Fi network, start MyAI with a LAN-bound host:

```bash
MYAI_HOST=0.0.0.0 python -m soul.webapp
```

On Windows PowerShell:

```powershell
$env:MYAI_HOST="0.0.0.0"
python -m soul.webapp
```

Then open `http://COMPUTER-LAN-IP:8000` on Android and use the browser's **Add to Home Screen** option. This is an installable-style web app, not a native APK. Do not expose this development server to the public internet.

## What 0.02 does

- Real text generation for orientation-based personality formation and chat.
- Ollama integration by default, plus direct local GGUF inference.
- Saved memories and recent conversation supplied as context to the model.
- No demo/fake response path. Missing or unreachable engines return a clear error.
- Ten-question orientation, persistent profile, memories and chat UI.
- Versioned separately from the preserved 0.01 checkpoint.

## Privacy and security

The Ollama and GGUF options run inference on the configured machine. No cloud model provider is called by this version. Keep the computer and its data directory private. The beta has no user login or remote authentication; only use it on a trusted private network. Do not publicly deploy it until authentication, HTTPS and access controls have been added.

## Test

```bash
pip install -e ".[web,test]"
pytest -q
```

## Version preservation

Soul 0.0 and 0.01 remain separate checkpoints. This version is 0.02. Every accepted change gets a new sequential version and its own checkpoint; earlier versions are never overwritten.


## Android phone build 0.3.6

The Android beta source is in `phone_app/`. The GitHub Actions build runs Flutter analysis and tests, builds the debug APK, and publishes the APK as a direct GitHub Release asset. The Actions ZIP artifact remains as a secondary build record.

Version 0.3.6 restores the full twenty-question orientation and keeps the prior 0.3.5 branch unchanged.
