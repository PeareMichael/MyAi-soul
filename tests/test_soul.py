import json
import pytest
from soul.mind import Soul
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
