# MyAI – The Foundation | Soul 0.03 Beta

**Soul 0.03 introduces the resonant-line voice interface.** It preserves the Soul 0.02 mind core and phone-friendly web beta while replacing the busy screen with one calm line that moves while MyAI thinks and speaks.

## What changed in 0.03

- Minimal phone-first interface: one responsive line, conversation and message field.
- Browser speech output for MyAI replies, using an available English system voice where possible.
- The line animates while MyAI is speaking and gives a small pulse at speech word boundaries where the browser exposes them.
- The ten-question orientation and existing chat API are preserved.
- Previous Soul 0.0, 0.01 and 0.02 checkpoints are not overwritten.

The line is a speech-state visualiser, not a microphone waveform or an analysis of the audio signal. Speech availability and voice quality depend on the browser and installed Android text-to-speech voices. If speech synthesis is unavailable, replies remain readable in the conversation.

## Run

Install and start a local language engine as described in the 0.02 instructions below. The recommended setup is Ollama on the computer hosting MyAI:

```bash
ollama pull llama3.2:3b
python -m venv .venv
# Windows: .venv\\Scripts\\activate
# macOS/Linux: source .venv/bin/activate
pip install -e ".[web,test]"
python -m soul.webapp
```

Open `http://127.0.0.1:8000` on the host. For an Android phone on the same trusted Wi-Fi network, set `MYAI_HOST=0.0.0.0`, start the server, then open `http://COMPUTER-LAN-IP:8000` on the phone and use the browser's **Add to Home Screen** option.

To use a local GGUF model instead, install `pip install -e ".[web,local,test]"`, set `MYAI_PROVIDER=gguf` and `MYAI_MODEL_PATH` to the model file, then start the app. Model weights are not bundled.

## Privacy and security

Inference and data storage remain on the configured host. Conversation, orientation and memories are stored in the server's private data directory. This beta has no remote authentication; only use it on a trusted private network. Do not expose the development server publicly.

## Test

```bash
pip install -e ".[web,test]"
pytest -q
```

## Version preservation

Soul 0.0, 0.01 and 0.02 remain separate checkpoints. This 0.03 milestone is kept on its own branch. Every accepted significant change gets a new version checkpoint; earlier versions are never overwritten.
