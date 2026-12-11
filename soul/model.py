"""Real language-model adapters. No simulated or demo responses are provided."""
from __future__ import annotations

import json
import os
from typing import Protocol
from urllib.error import URLError, HTTPError
from urllib.request import Request, urlopen


class LanguageModel(Protocol):
    def generate(self, system: str, user: str, max_tokens: int = 220) -> str: ...


class EngineUnavailable(RuntimeError):
    """Raised when a real language engine is not configured or reachable."""


class OllamaModel:
    """Connect to a locally running Ollama server using its chat API."""

    def __init__(self, model: str = "llama3.2:3b", base_url: str = "http://127.0.0.1:11434", timeout: int = 180):
        self.model = model
        self.base_url = base_url.rstrip("/")
        self.timeout = timeout

    def generate(self, system: str, user: str, max_tokens: int = 220) -> str:
        payload = {
            "model": self.model,
            "stream": False,
            "messages": [
                {"role": "system", "content": system},
                {"role": "user", "content": user},
            ],
            "options": {"temperature": 0.7, "top_p": 0.9, "num_predict": max_tokens},
        }
        request = Request(
            self.base_url + "/api/chat",
            data=json.dumps(payload).encode("utf-8"),
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        try:
            with urlopen(request, timeout=self.timeout) as response:
                result = json.loads(response.read().decode("utf-8"))
        except HTTPError as exc:
            detail = exc.read().decode("utf-8", errors="replace")[:500]
            raise EngineUnavailable(f"Ollama returned HTTP {exc.code}: {detail}") from exc
        except (URLError, TimeoutError, OSError) as exc:
            raise EngineUnavailable(
                f"Cannot reach Ollama at {self.base_url}. Start Ollama and make sure model '{self.model}' is installed."
            ) from exc
        content = result.get("message", {}).get("content", "").strip()
        if not content:
            raise EngineUnavailable("The language engine returned an empty response.")
        return content


class LocalGGUFModel:
    """Run a GGUF instruction model directly in this Python process."""

    def __init__(self, model_path: str, context_size: int = 4096, threads: int | None = None):
        if not model_path:
            raise EngineUnavailable("Set MYAI_MODEL_PATH to a GGUF model file.")
        try:
            from llama_cpp import Llama
        except ImportError as exc:
            raise EngineUnavailable('Install the local extra: pip install -e ".[local]".') from exc
        if not os.path.isfile(model_path):
            raise EngineUnavailable(f"GGUF model file not found: {model_path}")
        self._llm = Llama(model_path=model_path, n_ctx=context_size, n_threads=threads, verbose=False)

    def generate(self, system: str, user: str, max_tokens: int = 220) -> str:
        result = self._llm.create_chat_completion(
            messages=[{"role": "system", "content": system}, {"role": "user", "content": user}],
            temperature=0.7, top_p=0.9, max_tokens=max_tokens,
        )
        content = result["choices"][0]["message"]["content"]
        if not content or not content.strip():
            raise EngineUnavailable("The language engine returned an empty response.")
        return content.strip()


def configured_model():
    """Build the selected real engine. None means not configured, never a fake model."""
    provider = os.environ.get("MYAI_PROVIDER", "ollama").strip().lower()
    if provider == "ollama":
        return OllamaModel(
            model=os.environ.get("MYAI_OLLAMA_MODEL", "llama3.2:3b"),
            base_url=os.environ.get("MYAI_OLLAMA_URL", "http://127.0.0.1:11434"),
        )
    if provider == "gguf":
        path = os.environ.get("MYAI_MODEL_PATH")
        return LocalGGUFModel(path) if path else None
    raise EngineUnavailable("MYAI_PROVIDER must be 'ollama' or 'gguf'.")
