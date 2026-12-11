"""Phone-friendly web beta for MyAI – The Foundation."""
from __future__ import annotations

import os
from pathlib import Path
from typing import Any

from fastapi import FastAPI, HTTPException
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field

from .mind import Soul
from .model import EngineUnavailable, configured_model

BASE_DIR = Path(__file__).resolve().parent
STATIC_DIR = BASE_DIR / "static"
DATA_DIR = Path(os.environ.get("MYAI_DATA_DIR", str(Path.home() / ".myai-soul"))).expanduser()
_model = configured_model()
mind = Soul(DATA_DIR, _model)

app = FastAPI(title="MyAI – The Foundation", version="0.02", description="Private, self-hosted beta interface for MyAI Soul.")
app.mount("/static", StaticFiles(directory=STATIC_DIR), name="static")


class AnswerInput(BaseModel):
    key: str = Field(min_length=1, max_length=80)
    answer: str = Field(min_length=1, max_length=12000)


class ChatInput(BaseModel):
    message: str = Field(min_length=1, max_length=12000)


class MemoryInput(BaseModel):
    text: str = Field(min_length=1, max_length=12000)
    topic: str = Field(default="general", max_length=100)


def require_engine():
    if mind.model is None:
        raise HTTPException(
            status_code=503,
            detail="Language engine not configured. Set MYAI_PROVIDER=ollama and install/start Ollama with a model, or configure MYAI_PROVIDER=gguf and MYAI_MODEL_PATH.",
        )


@app.get("/")
def home():
    return FileResponse(STATIC_DIR / "index.html")


@app.get("/manifest.webmanifest")
def manifest():
    return FileResponse(STATIC_DIR / "manifest.webmanifest", media_type="application/manifest+json")


@app.get("/api/status")
def status() -> dict[str, Any]:
    provider = os.environ.get("MYAI_PROVIDER", "ollama").lower()
    model_name = getattr(_model, "model", None) or (Path(os.environ.get("MYAI_MODEL_PATH", "")).name if _model else None)
    return {
        "app": "MyAI – The Foundation",
        "version": "0.02",
        "model": model_name or "not configured",
        "provider": provider if _model else "none",
        "intelligent_chat_ready": _model is not None,
        "engine_configured": _model is not None,
        "orientation_complete": mind.orientation_complete,
        "orientation_answered": len(mind.answers),
        "orientation_total": 10,
    }


@app.get("/api/orientation")
def orientation() -> dict[str, Any]:
    question = mind.next_question()
    return {
        "complete": mind.orientation_complete,
        "answered": len(mind.answers),
        "total": 10,
        "question": ({"key": question.key, "prompt": question.prompt} if question else None),
        "profile": mind.profile if mind.orientation_complete else None,
    }


@app.post("/api/orientation")
def answer_orientation(payload: AnswerInput):
    require_engine()
    try:
        mind.answer_orientation(payload.key, payload.answer)
    except EngineUnavailable as exc:
        raise HTTPException(status_code=503, detail=str(exc)) from exc
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    question = mind.next_question()
    return {
        "complete": mind.orientation_complete,
        "answered": len(mind.answers),
        "question": ({"key": question.key, "prompt": question.prompt} if question else None),
        "profile": mind.profile if mind.orientation_complete else None,
    }


@app.post("/api/profile")
def create_profile():
    require_engine()
    try:
        return {"profile": mind.create_personality()}
    except (EngineUnavailable, ValueError) as exc:
        raise HTTPException(status_code=503, detail=str(exc)) from exc


@app.post("/api/chat")
def chat(payload: ChatInput):
    require_engine()
    if not mind.orientation_complete:
        raise HTTPException(status_code=409, detail="Complete the 10-question orientation before chatting.")
    try:
        return {"reply": mind.respond(payload.message)}
    except EngineUnavailable as exc:
        raise HTTPException(status_code=503, detail=str(exc)) from exc
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc


@app.get("/api/memories")
def memories():
    return {"memories": mind.memories}


@app.post("/api/memories")
def add_memory(payload: MemoryInput):
    try:
        item = mind.add_memory(payload.text, payload.topic)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    return {"memory": item, "count": len(mind.memories)}


@app.get("/api/conversation")
def conversation():
    return {"messages": mind.history[-100:]}


@app.get("/api/profile")
def profile():
    return {"profile": mind.profile}


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("soul.webapp:app", host=os.environ.get("MYAI_HOST", "127.0.0.1"),
                port=int(os.environ.get("PORT", "8000")), reload=False)
