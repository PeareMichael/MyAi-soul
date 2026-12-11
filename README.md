# MyAI – The Foundation | Soul 0.01 Beta

**Soul 0.01 adds a phone-friendly web app to the preserved Soul 0.0 mind core.** The interface includes orientation, conversation, user-managed memories, a developing-personality view, and model status. It is a self-hosted beta, not a finished autonomous mind.

## Run the beta

Requires Python 3.10+.

```bash
python -m venv .venv
# Windows: .venv\\Scripts\\activate
# macOS/Linux: source .venv/bin/activate
pip install -e ".[web]"
python -m soul.webapp
```

Open http://127.0.0.1:8000 in a browser. On Android, the phone and computer must be on the same trusted Wi-Fi network; start the server with `MYAI_HOST=0.0.0.0 python -m soul.webapp` (PowerShell: `$env:MYAI_HOST="0.0.0.0"; python -m soul.webapp`) and open `http://COMPUTER-LAN-IP:8000` on the phone. You can then use the browser's **Add to Home Screen** option. Do not expose this development server to the public internet.

## Enable real local AI

The default is explicitly labelled demo mode. To enable real responses, install a compatible local GGUF model and the optional backend:

```bash
pip install -e ".[web,local]"
```

Set `MYAI_MODEL_PATH` to the absolute path of your GGUF instruction model before starting the server. For example on macOS/Linux:

```bash
export MYAI_MODEL_PATH="/absolute/path/to/model.gguf"
python -m soul.webapp
```

On Windows PowerShell:

```powershell
$env:MYAI_MODEL_PATH="C:\\path\\to\\model.gguf"
python -m soul.webapp
```

The model is not bundled. Model size and speed depend on the computer. The app does not call a cloud AI provider.

## Hosting

A Render blueprint is included as an optional deployment route. Review the service plan, persistent disk cost, privacy and security settings before deploying. Do not publish this app without HTTPS and appropriate access controls: the beta currently has no user login, and anyone who can reach the service may be able to access its data.

## Data and privacy

By default, JSON state is stored in `~/.myai-soul/`; set `MYAI_DATA_DIR` to change it. Orientation answers, personality profile, memories and chat history are kept separately. Keep the data directory private and back it up securely.

## Checkpoint 0.01 scope

- Responsive, installable-style web interface for mobile browsers.
- Ten-question orientation and orientation-derived initial profile.
- Chat connected to the Soul conversation pipeline.
- Separate user-managed memory list and profile view.
- API status panel indicating demo versus local-model mode.
- Local JSON persistence; no authentication in this first beta.

## Test

```bash
pip install -e ".[web,test]"
pytest -q
```

## Version preservation

Soul 0.0 remains the original core checkpoint. Soul 0.01 is a separate beta branch/checkpoint. Every accepted change from now on receives the next sequential version number (0.02, 0.03, …), a separate Git checkpoint/tag and release notes. Never overwrite earlier checkpoints; test changes before accepting them and retain the last working version as fallback.

## Honest limitations

This is an early beta. It is not proof of consciousness or an independently autonomous being. The fallback engine is only for wiring checks; meaningful conversation requires a compatible local instruction model. The current interface has no account system, remote authentication, or multi-user isolation. The optional Render setup is not a public launch recommendation without security work.
