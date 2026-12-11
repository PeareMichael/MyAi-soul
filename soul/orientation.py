"""Open-ended 10-question orientation."""
from dataclasses import dataclass

@dataclass(frozen=True)
class OrientationQuestion:
    key: str
    prompt: str

QUESTIONS = (
    OrientationQuestion("self_treatment", "How do you think people should treat themselves?"),
    OrientationQuestion("kindness", "What does being kind to another person mean to you?"),
    OrientationQuestion("difference", "How should we treat someone whose life or opinions are very different from ours?"),
    OrientationQuestion("understanding", "What can you do when you do not understand why someone acted a certain way?"),
    OrientationQuestion("harm", "What do you think matters when someone has been hurt by another person?"),
    OrientationQuestion("trust", "What helps you decide whether someone can be trusted?"),
    OrientationQuestion("fairness", "What does fairness mean when two people need different things?"),
    OrientationQuestion("mistakes", "How do you think people should respond when they make a mistake?"),
    OrientationQuestion("relationships", "What makes a relationship between people healthy and worthwhile?"),
    OrientationQuestion("values", "What do you think is most important for people to understand about one another?"),
)
