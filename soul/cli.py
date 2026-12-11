"""Simple terminal shell for the standalone Soul core."""
import argparse
from pathlib import Path
from .mind import Soul
from .model import LocalGGUFModel

def main():
    parser = argparse.ArgumentParser(description="MyAI – The Foundation | Soul 0.0")
    parser.add_argument("--model", help="Path to a local GGUF instruction model")
    parser.add_argument("--data-dir", default=str(Path.home() / ".myai-soul"))
    args = parser.parse_args()
    model = LocalGGUFModel(args.model) if args.model else None
    soul = Soul(args.data_dir, model)
    print("\nMyAI Soul 0.0 — standalone mind core")
    if args.model:
        print("Local model loaded. Inference stays on this machine.")
    else:
        print("DEMO MODE: no real language model loaded. Install a local GGUF to enable conversation.")
    while True:
        if not soul.orientation_complete:
            q = soul.next_question()
            print(f"\nOrientation {len(soul.answers)+1}/10: {q.prompt}")
            answer = input("> ").strip()
            if answer.lower() in {"/quit", "/exit"}: break
            try:
                soul.answer_orientation(q.key, answer)
            except ValueError as exc:
                print(exc)
            if soul.orientation_complete:
                print("\nOrientation saved. Initial personality foundation created.")
            continue
        command = input("\nYou (or /memory TEXT, /quit): ").strip()
        if command.lower() in {"/quit", "/exit"}: break
        if command.startswith("/memory "):
            soul.add_memory(command[8:])
            print("Saved as a separate user memory; personality was not changed.")
            continue
        try:
            print("\nMyAI:", soul.respond(command))
        except ValueError as exc:
            print(exc)

if __name__ == "__main__":
    main()
