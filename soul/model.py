"""Language-model boundary. Local GGUF is optional; no network backend exists."""
from typing import Protocol

class LanguageModel(Protocol):
    def generate(self, system: str, user: str, max_tokens: int = 220) -> str: ...

class LocalGGUFModel:
    def __init__(self, model_path: str, context_size: int = 2048, threads: int | None = None):
        try:
            from llama_cpp import Llama
        except ImportError as exc:
            raise RuntimeError('Install the local extra: pip install -e ".[local]"') from exc
        self._llm = Llama(model_path=model_path, n_ctx=context_size, n_threads=threads, verbose=False)

    def generate(self, system: str, user: str, max_tokens: int = 220) -> str:
        result = self._llm.create_chat_completion(
            messages=[{"role": "system", "content": system}, {"role": "user", "content": user}],
            temperature=0.7, top_p=0.9, max_tokens=max_tokens,
        )
        return result["choices"][0]["message"]["content"].strip()

class DemoModel:
    """Clearly labelled wiring fallback; not a substitute for a real language model."""
    def generate(self, system: str, user: str, max_tokens: int = 220) -> str:
        if "Return JSON" in system:
            return ('{"summary":"A starting profile is not available yet; this is a neutral placeholder.",'
                    '"tendencies":["curious","still developing"],"uncertainties":["The orientation has not been interpreted by a real model."]}')
        return ("I'm running in demonstration mode, so I can't properly understand that yet. "
                "Add a local instruction model to begin real conversations.")
