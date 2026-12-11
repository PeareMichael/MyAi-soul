"""Soul orchestration: orientation, personality, memory and conversation."""
from datetime import datetime, timezone
import json
import re
from .model import EngineUnavailable, LanguageModel
from .orientation import QUESTIONS
from .storage import JsonStore

PROFILE_SYSTEM = """Return JSON only. Interpret the complete orientation as tentative behavioural tendencies, not a diagnosis or fixed label. Do not infer traits unsupported by the answers. Preserve uncertainty. The profile is a guide for response style, not permission to endorse harm. Return JSON with keys: summary (string), tendencies (array of strings), uncertainties (array of strings)."""


class Soul:
    def __init__(self, data_dir, model: LanguageModel | None = None):
        self.store = JsonStore(data_dir)
        self.model = model
        self.answers = self.store.read("orientation", {})
        self.profile = self.store.read("personality", None)
        self.memories = self.store.read("memories", [])
        self.history = self.store.read("conversation", [])

    @property
    def orientation_complete(self):
        return all(q.key in self.answers for q in QUESTIONS)

    def _require_engine(self):
        if self.model is None:
            raise EngineUnavailable(
                "No language engine is configured. Set up Ollama with a model, or configure a local GGUF model."
            )

    def next_question(self):
        return next((q for q in QUESTIONS if q.key not in self.answers), None)

    def answer_orientation(self, key: str, answer: str):
        self._require_engine()
        question = next((q for q in QUESTIONS if q.key == key), None)
        if question is None:
            raise ValueError("Unknown orientation question")
        answer = answer.strip()
        if not answer:
            raise ValueError("An answer cannot be empty")
        if key in self.answers:
            raise ValueError("Orientation answers are locked once saved")
        self.answers[key] = {"question": question.prompt, "answer": answer, "recorded_at": self._now()}
        self.store.write("orientation", self.answers)
        if self.orientation_complete:
            self.create_personality()

    def create_personality(self):
        self._require_engine()
        if not self.orientation_complete:
            raise ValueError("Complete all 10 orientation answers first")
        source = "\n".join(f"{v['question']}\nAnswer: {v['answer']}" for v in self.answers.values())
        raw = self.model.generate(PROFILE_SYSTEM, "Interpret these ten answers together:\n" + source, 500)
        try:
            profile = json.loads(raw)
        except json.JSONDecodeError:
            profile = {"summary": raw[:1200], "tendencies": [], "uncertainties": ["The model did not return structured JSON."]}
        profile["created_at"] = self._now()
        profile["source_question_keys"] = list(self.answers.keys())
        self.profile = profile
        self.store.write("personality", profile)
        return profile

    def add_memory(self, text: str, topic: str = "general"):
        text = text.strip()
        if not text:
            raise ValueError("Memory cannot be empty")
        item = {"text": text, "topic": topic.strip() or "general", "recorded_at": self._now(), "source": "user"}
        self.memories.append(item)
        self.store.write("memories", self.memories)
        return item

    def retrieve_memories(self, query: str, limit: int = 5):
        terms = set(re.findall(r"[a-z0-9']+", query.lower()))
        scored = []
        for item in self.memories:
            words = set(re.findall(r"[a-z0-9']+", (item["text"] + " " + item["topic"]).lower()))
            score = len(terms & words)
            if score:
                scored.append((score, item))
        scored.sort(key=lambda pair: pair[0], reverse=True)
        return [item for _, item in scored[:limit]]

    def respond(self, message: str):
        self._require_engine()
        message = message.strip()
        if not message:
            raise ValueError("Message cannot be empty")
        memories = self.retrieve_memories(message)
        system = ("You are the language engine for MyAI Soul. Speak naturally and concisely. "
                  "Do not claim to be conscious or have human feelings. Distinguish facts, user-provided memories, "
                  "and uncertainty. Never invent a user memory. If relevant information is absent, say you do not "
                  "know from what the user has taught you and ask one clear question. Do not encourage harm.")
        if self.profile:
            system += "\nOrientation-derived behavioural foundation (tentative; not factual authority): " + json.dumps(self.profile, ensure_ascii=False)
        else:
            system += "\nOrientation is not complete; do not pretend a personality foundation exists."
        context = {"relevant_user_memories": memories, "recent_conversation": self.history[-8:]}
        reply = self.model.generate(system, json.dumps({"context": context, "message": message}, ensure_ascii=False), 260)
        self.history.append({"user": message, "assistant": reply, "recorded_at": self._now()})
        self.store.write("conversation", self.history)
        return reply

    @staticmethod
    def _now():
        return datetime.now(timezone.utc).isoformat()
