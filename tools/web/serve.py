#!/usr/bin/env python3
"""Serves the web build in build/web/site to try it, also to a phone in the same network.

    python3 tools/web/serve.py [port]"""
import http.server, os, socket, sys

SITE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "build", "web", "site")


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm", ".js": "text/javascript"}

    def __init__(self, *args, **more):
        super().__init__(*args, directory=SITE, **more)

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def log_message(self, *_):
        pass


def here():
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
        try:
            s.connect(("192.0.2.1", 9))  # sends nothing: it only says by which address one would go out
            return s.getsockname()[0]
        except OSError:
            return "localhost"


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8060
    print("http://localhost:%d/  or, from a phone, http://%s:%d/" % (port, here(), port), flush=True)
    http.server.ThreadingHTTPServer(("", port), Handler).serve_forever()
