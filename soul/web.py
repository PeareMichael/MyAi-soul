"""Local browser interface for Soul 0.0. Binds to loopback only."""
import argparse
import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse
from .mind import Soul
from .model import LocalGGUFModel

STATIC = Path(__file__).with_name("static")

def make_handler(soul):
    class Handler(BaseHTTPRequestHandler):
        def send_json(self, status, value):
            body = json.dumps(value, ensure_ascii=False).encode("utf-8")
            self.send_response(status)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)

        def read_json(self):
            try:
                length = int(self.headers.get("Content-Length", "0"))
                if length < 0 or length > 32768:
                    raise ValueError
                return json.loads(self.rfile.read(length) or b"{}")
            except (ValueError, json.JSONDecodeError) as exc:
                raise ValueError("Send a valid, small JSON request") from exc

        def do_GET(self):
            path = urlparse(self.path).path
            if path == "/api/state":
                q = soul.next_question()
                self.send_json(200, {
                    "orientation_complete": soul.orientation_complete,
                    "question": {"key": q.key, "prompt": q.prompt} if q else None,
                    "demo_mode": soul.model.__class__.__name__ == "DemoModel",
                })
            elif path in ("/", "/index.html"):
                body = (STATIC / "index.html").read_bytes()
                self.send_response(200)
                self.send_header("Content-Type", "text/html; charset=utf-8")
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)
            else:
                self.send_json(404, {"error": "Not found"})

        def do_POST(self):
            path = urlparse(self.path).path
            try:
                data = self.read_json()
                if path == "/api/orientation":
                    soul.answer_orientation(str(data.get("key", "")), str(data.get("answer", "")))
                    q = soul.next_question()
                    self.send_json(200, {
                        "orientation_complete": soul.orientation_complete,
                        "question": {"key": q.key, "prompt": q.prompt} if q else None,
                    })
                elif path == "/api/chat":
                    self.send_json(200, {"reply": soul.respond(str(data.get("message", "")))})
                elif path == "/api/memory":
                    item = soul.add_memory(str(data.get("text", "")), str(data.get("topic", "general")))
                    self.send_json(200, {"saved": True, "memory": item})
                else:
                    self.send_json(404, {"error": "Not found"})
            except (ValueError, TypeError) as exc:
                self.send_json(400, {"error": str(exc)})

        def log_message(self, fmt, *args):
            return
    return Handler

def main():
    parser = argparse.ArgumentParser(description="Run the local Soul 0.0 line interface")
    parser.add_argument("--model", help="Path to a local GGUF instruction model")
    parser.add_argument("--data-dir", default=str(Path.home() / ".myai-soul"))
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    model = LocalGGUFModel(args.model) if args.model else None
    soul = Soul(args.data_dir, model)
    server = ThreadingHTTPServer(("127.0.0.1", args.port), make_handler(soul))
    print(f"Soul is local at http://127.0.0.1:{args.port}")
    if not args.model:
        print("DEMO MODE: supply --model with a local GGUF for real language generation.")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nStopping Soul.")
    finally:
        server.server_close()

if __name__ == "__main__":
    main()
