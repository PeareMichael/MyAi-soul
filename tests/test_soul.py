from soul.orientation import QUESTIONS
from soul.mind import Soul

class EchoModel:
    def generate(self, system, user, max_tokens=220):
        if "Return JSON" in system:
            return '{"summary":"curious","tendencies":["curious"],"uncertainties":[]}'
        return "I hear you."

def test_orientation_and_memory(tmp_path):
    soul = Soul(tmp_path, EchoModel())
    assert len(QUESTIONS) == 10
    for q in QUESTIONS:
        soul.answer_orientation(q.key, "I value curiosity and kindness.")
    assert soul.orientation_complete
    assert soul.profile["summary"] == "curious"
    item = soul.add_memory("I enjoy astronomy", "interests")
    assert soul.retrieve_memories("astronomy")[0] == item
    assert soul.respond("Tell me about astronomy") == "I hear you."
    reopened = Soul(tmp_path, EchoModel())
    assert reopened.orientation_complete
    assert reopened.memories[0]["text"] == "I enjoy astronomy"
