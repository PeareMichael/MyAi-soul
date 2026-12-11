"""Terminal shell for MyAI – The Foundation Soul."""
import argparse
from pathlib import Path
from .mind import Soul
from .model import EngineUnavailable, LocalGGUFModel, OllamaModel


def main():
    parser = argparse.ArgumentParser(description="MyAI – The Foundation | Soul")
    parser.add_argument("--model", help="Path to a local GGUF instruction model")
    parser.add_argument("--data-dir", default=str(Path.home() / ".myai-soul"))
    args = parser.parse_args()
    try:
        model = LocalGGUFModel(args.model) if args.model else OllamaModel()
        soul = Soul(args.data_dir, model)
        print("\nMyAI – The Foundation | real language engine")
        print("Using local GGUF." if args.model else "Using Ollama (default model: llama3.2:3b).")
        while True:
            if not soul.orientation_complete:
                q = soul.next_question()
                print(f"\nOrientation {len(soul.answers)+1}/10: {q.prompt}")
                answer = input("> ").strip()
                if answer.lower() in {"/quit", "/exit"}:
                    break
                try:
                    soul.answer_orientation(q.key, answer)
                except (ValueError, EngineUnavailable) as exc:
                    print(f"Engine/answer error: {exc}")
                if soul.orientation_complete and soul.profile:
                    print("\nOrientation saved. Initial personality foundation created.")
                continue
            command = input("\nYou (or /memory TEXT, /quit): ").strip()
            if command.lower() in {"/quit", "/exit"}:
                break
            if command.startswith("/memory "):
                soul.add_memory(command[8:])
                print("Saved as a separate user memory.")
                continue
            try:
                print("\nMyAI:", soul.respond(command))
            except (ValueError, EngineUnavailable) as exc:
                print(f"Engine error: {exc}")
    except EngineUnavailable as exc:
        raise SystemExit(f"Language engine setup error: {exc}") from exc


if __name__ == "__main__":
    main()
