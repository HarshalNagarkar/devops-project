import json, os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

with open(os.environ["APP_CONFIG"]) as f:
    CONFIG = json.load(f)

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            code, body = 200, {"status": "ok"}
        elif self.path == "/":
            code, body = 200, {"app": CONFIG["app_name"], "message": CONFIG["message"]}
        else:
            code, body = 404, {"error": "not found"}
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(json.dumps(body).encode())

ThreadingHTTPServer((os.environ["APP_HOST"], int(os.environ["APP_PORT"])), Handler).serve_forever()
