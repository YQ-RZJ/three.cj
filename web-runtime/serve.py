#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Static server for three.cj web demos (COOP/COEP enabled).

Threaded wasm builds import shared memory and require cross-origin isolation.
This server makes the sibling three.cj / three.cj-cxx-hub directory available
under one origin and sends the required headers.
"""

import functools
import http.server
import os
import sys


WEB_DIR = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(WEB_DIR))


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {
        **http.server.SimpleHTTPRequestHandler.extensions_map,
        ".wasm": "application/wasm",
        ".js": "text/javascript",
        ".mjs": "text/javascript",
    }

    def end_headers(self):
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        self.send_header("Cache-Control", "no-store")
        super().end_headers()


def main():
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8000
    handler = functools.partial(Handler, directory=ROOT)
    http.server.ThreadingHTTPServer.allow_reuse_address = True
    with http.server.ThreadingHTTPServer(("127.0.0.1", port), handler) as httpd:
        print("serving %s at http://localhost:%d/" % (ROOT, port))
        httpd.serve_forever()


if __name__ == "__main__":
    main()
