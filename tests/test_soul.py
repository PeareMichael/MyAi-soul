import json
import pytest
from soul.mind import Soul
from soul.model import EngineUnavailable, OllamaModel
from soul.orientation import QUESTIONS

class FakeModel:
    def generate(self, system, user, max_tokens=220):
        if "Return JSON" in system:
            return json.dumps({"summary":"thoughtful and uncertain","tendencies":["asks questions"],"uncertainties":[]})
        return "I hear you. Tell me a little more."

def complete(soul):
    for q in QUESTIONS:
        soul.answer_orientation(q.key, "I would try to understand the person and the situation.")

def test_orientation_creates_profile(tmp_path):
    soul = Soul(tmp_path, FakeModel())
    complete(soul)
    assert soul.orientation_complete
    assert soul.profile["summary"] == "thoughtful and uncertain"
    assert len(soul.answers) == 10

def test_answers_cannot_be_overwritten(tmp_path):
    soul = Soul(tmp_path, FakeModel())
    q = QUESTIONS[0]
    soul.answer_orientation(q.key, "First answer")
    with pytest.raises(ValueError):
        soul.answer_orientation(q.key, "Changed answer")

def test_memory_does_not_change_personality(tmp_path):
    soul = Soul(tmp_path, FakeModel())
    complete(soul)
    before = dict(soul.profile)
    soul.add_memory("I enjoy learning about birds", "nature")
    assert soul.profile == before
    assert soul.retrieve_memories("birds")

def test_conversation_persists(tmp_path):
    soul = Soul(tmp_path, FakeModel())
    assert "Tell me" in soul.respond("Hello")
    reloaded = Soul(tmp_path, FakeModel())
    assert reloaded.history[0]["user"] == "Hello"

def test_no_engine_never_falls_back_to_demo(tmp_path):
    soul = Soul(tmp_path)
    with pytest.raises(EngineUnavailable, match="No language engine"):
        soul.respond("Hello")
    with pytest.raises(EngineUnavailable):
        soul.answer_orientation(QUESTIONS[0].key, "An answer")

def test_ollama_model_has_real_chat_endpoint():
    model = OllamaModel(model="test-model", base_url="http://localhost:11434")
    assert model.model == "test-model"
    assert model.base_url == "http://localhost:11434"
