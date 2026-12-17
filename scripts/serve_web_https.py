"""Serve the Flutter web build and proxy API calls to Render.

The phone opens the public HTTPS URL. The browser only talks to that URL.
This process forwards known API paths to the existing backend, because that
backend rejects every origin except localhost.
"""

from __future__ import annotations

import argparse
import gzip
import os
import urllib.error
import urllib.request
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit

REMOTE = "https://wakemate-api-4-0-qtgs.onrender.com"
API_PREFIXES = (
    "/login",
    "/auth",
    "/users",
    "/calculate",
    "/recommendations",
    "/questionnaire_links",
)
STRIPPED_REQUEST_HEADERS = {
    "host",
    "content-length",
    "connection",
    "accept-encoding",
    "origin",
    "referer",
}
STRIPPED_RESPONSE_HEADERS = {
    "connection",
    "transfer-encoding",
    "content-encoding",
    "content-length",
    "access-control-allow-origin",
    "access-control-allow-headers",
    "access-control-allow-methods",
    "access-control-allow-credentials",
}


def is_api(path: str) -> bool:
    clean = urlsplit(path).path
    return any(clean == prefix or clean.startswith(prefix + "/") or clean.startswith(prefix + "?") for prefix in API_PREFIXES) or any(
        clean.startswith(prefix) and prefix != "/" for prefix in API_PREFIXES
    )


class WebHandler(SimpleHTTPRequestHandler):
    def _proxy(self) -> None:
        length = int(self.headers.get("Content-Length", "0") or "0")
        body = self.rfile.read(length) if length else None
        headers = {
            key: value
            for key, value in self.headers.items()
            if key.lower() not in STRIPPED_REQUEST_HEADERS
        }
        request = urllib.request.Request(
            REMOTE + self.path,
            data=body,
            headers=headers,
            method=self.command,
        )
        try:
            with urllib.request.urlopen(request, timeout=120) as response:
                payload = response.read()
                status = response.status
                response_headers = response.headers
        except urllib.error.HTTPError as error:
            payload = error.read()
            status = error.code
            response_headers = error.headers
        except Exception as error:
            message = f"API proxy failed: {error}".encode()
            self.send_response(502)
            self.send_header("Content-Type", "text/plain; charset=utf-8")
            self.send_header("Content-Length", str(len(message)))
            self.end_headers()
            self.wfile.write(message)
            return

        self.send_response(status)
        for key, value in response_headers.items():
            if key.lower() in STRIPPED_RESPONSE_HEADERS:
                continue
            self.send_header(key, value)
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def _serve_app(self) -> None:
        local = self.translate_path(self.path.split("?", 1)[0])
        if not os.path.isfile(local):
            self.path = "/index.html"
            local = self.translate_path("/index.html")
        if self._send_gzip(local):
            return
        super().do_GET()

    def _send_gzip(self, local: str) -> bool:
        if "gzip" not in self.headers.get("Accept-Encoding", "").lower():
            return False
        if os.path.splitext(local)[1].lower() not in {
            ".js",
            ".mjs",
            ".wasm",
            ".json",
            ".html",
            ".css",
            ".svg",
        }:
            return False
        with open(local, "rb") as source:
            payload = gzip.compress(source.read(), compresslevel=6)
        content_type = self.guess_type(local)
        self.send_response(200)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Encoding", "gzip")
        self.send_header("Content-Length", str(len(payload)))
        self.send_header("Cache-Control", "no-cache")
        self.end_headers()
        try:
            self.wfile.write(payload)
        except (BrokenPipeError, ConnectionResetError, ConnectionAbortedError):
            return True
        return True

    def do_GET(self) -> None:
        if is_api(self.path):
            self._proxy()
            return
        self._serve_app()

    def do_HEAD(self) -> None:
        if is_api(self.path):
            self._proxy()
            return
        super().do_HEAD()

    def do_POST(self) -> None:
        self._proxy() if is_api(self.path) else self.send_error(404)

    def do_PUT(self) -> None:
        self._proxy() if is_api(self.path) else self.send_error(404)

    def do_PATCH(self) -> None:
        self._proxy() if is_api(self.path) else self.send_error(404)

    def do_DELETE(self) -> None:
        self._proxy() if is_api(self.path) else self.send_error(404)

    def do_OPTIONS(self) -> None:
        if is_api(self.path):
            self._proxy()
            return
        self.send_error(404)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, default=8080)
    parser.add_argument("--directory", default="build/web")
    args = parser.parse_args()
    directory = os.path.abspath(args.directory)
    if not os.path.isdir(directory):
        raise SystemExit(f"Web build not found: {directory}")

    def handler(*handler_args, **handler_kwargs):
        return WebHandler(*handler_args, directory=directory, **handler_kwargs)

    class Server(ThreadingHTTPServer):
        def handle_error(self, request, client_address):
            error = __import__("sys").exception()
            if isinstance(error, (BrokenPipeError, ConnectionResetError, ConnectionAbortedError)):
                return
            super().handle_error(request, client_address)

    server = Server(("127.0.0.1", args.port), handler)
    print(f"WakeMate web listening on http://127.0.0.1:{args.port}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
