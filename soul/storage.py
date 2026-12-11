"""Small, atomic JSON persistence; user data stays on this machine."""
import json
import os
from pathlib import Path
from threading import RLock
from typing import Any

class JsonStore:
    def __init__(self, directory: str | Path):
        self.directory = Path(directory).expanduser()
        self.directory.mkdir(parents=True, exist_ok=True)
        self._lock = RLock()

    def _path(self, name: str) -> Path:
        if "/" in name or "\\\\" in name or name.startswith("."):
            raise ValueError("Invalid store name")
        return self.directory / f"{name}.json"

    def read(self, name: str, default: Any):
        path = self._path(name)
        with self._lock:
            if not path.exists():
                return default
            return json.loads(path.read_text(encoding="utf-8"))

    def write(self, name: str, value: Any) -> None:
        path = self._path(name)
        with self._lock:
            temp = path.with_suffix(".json.tmp")
            temp.write_text(json.dumps(value, ensure_ascii=False, indent=2), encoding="utf-8")
            os.replace(temp, path)
