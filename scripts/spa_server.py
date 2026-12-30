#!/usr/bin/env python3
"""
Minimal SPA-aware HTTP static server for StudySpark Flutter Web CI tests.
Falls back to index.html for client-side routes (/splash, /login, /home, etc.)
and serves favicon.png for /favicon.ico requests.
"""

import os
import sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from functools import partial


class SPAHandler(SimpleHTTPRequestHandler):
    def do_GET(self):
        clean_path = self.path.split("?", 1)[0]
        if clean_path.startswith("/studyspark/"):
            clean_path = clean_path[len("/studyspark"):]
            self.path = clean_path
        if clean_path == "/favicon.ico":
            self.path = "/favicon.png"
        else:
            fs_path = self.translate_path(clean_path)
            if not os.path.exists(fs_path) or os.path.isdir(fs_path):
                # Serve index.html for SPA routes (like /login, /home, etc.)
                if "." not in os.path.basename(clean_path):
                    self.path = "/index.html"
        return super().do_GET()

    def log_message(self, format, *args):
        pass


def main():
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8080
    directory = sys.argv[2] if len(sys.argv) > 2 else "studyspark_app/build/web"
    handler = partial(SPAHandler, directory=directory)
    server = ThreadingHTTPServer(("127.0.0.1", port), handler)
    print(f"SPA server listening on http://127.0.0.1:{port} serving {directory}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
