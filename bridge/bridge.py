#!/usr/bin/env python3
"""Survplay bridge: runs `survplay --watch` and streams it to the browser.

Standard library only. The Ada program prints one JSON message per line
(docs/protocol.md). This server reads those lines, paces them according to
the chosen speed, and forwards them to every connected browser with
Server-Sent Events (SSE).

    python3 bridge/bridge.py                 # runs ./bin/survplay --watch
    python3 bridge/bridge.py --cmd "python3 bridge/fake_survplay.py"

Endpoints:
    GET  /events    SSE stream, one `data:` event per JSON message
    GET  /state     {"speed": "...", "running": true/false}
    POST /control   body {"speed": "pause|slow|normal|fast|turbo"}
    GET  /          files from frontend/ (the game screen); --static changes it
"""

import argparse
import json
import queue
import shlex
import subprocess
import sys
import threading
import time
from functools import partial
from http import HTTPStatus
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

# Steps per second for each speed. None means "as fast as Ada can go".
# The numbers match the mock-up in visao-final.html.
SPEEDS = {"pause": 0, "slow": 4, "normal": 16, "fast": 64, "turbo": None}

# In turbo, Ada produces hundreds of thousands of steps per second. No
# browser can draw that, so we forward at most this many steps per second
# and drop the rest. map/episode/done, and the step that ends an episode,
# are never dropped.
TURBO_FPS = 30

# How many messages may pile up for one browser before we give up on it.
CLIENT_QUEUE_SIZE = 2000

# An SSE comment sent when nothing happens, so proxies keep the connection.
HEARTBEAT_SECONDS = 15

# The game screen. bridge/static/ still holds the plain test page:
#     python3 bridge/bridge.py --static bridge/static
STATIC_DIR = Path(__file__).resolve().parent.parent / "frontend"


def log(message):
    print("[bridge] " + message, file=sys.stderr, flush=True)


class Hub:
    """Fan-out: one queue per connected browser.

    It also remembers the last `map`, `step` and `exit`, so a browser that connects
    in the middle of training can draw the board right away.
    """

    def __init__(self):
        self._lock = threading.Lock()
        self._clients = set()
        self._map = None
        self._last_step = None
        self._exit = None

    def subscribe(self):
        client = queue.Queue(maxsize=CLIENT_QUEUE_SIZE)
        with self._lock:
            for line in (self._map, self._last_step, self._exit):
                if line is not None:
                    client.put_nowait(line)
            self._clients.add(client)
        return client

    def unsubscribe(self, client):
        with self._lock:
            self._clients.discard(client)

    def publish(self, line, kind):
        with self._lock:
            if kind == "map":
                self._map = line
            elif kind == "step":
                self._last_step = line
            elif kind == "exit":
                self._exit = line
            for client in list(self._clients):
                try:
                    client.put_nowait(line)
                except queue.Full:
                    # A stuck browser must not slow everyone down.
                    self._clients.discard(client)
                    log("dropped a slow client")

    def count(self):
        with self._lock:
            return len(self._clients)


class Feed(threading.Thread):
    """Runs the Ada program and publishes its lines at the chosen speed.

    Pausing is simple: while paused we stop reading stdout. The pipe fills
    up, and Ada blocks on its next Put_Line until we read again. The
    training waits for us; nothing is lost.
    """

    def __init__(self, command, hub, speed="normal"):
        super().__init__(daemon=True)
        self.command = command
        self.hub = hub
        self._speed = speed
        self._changed = threading.Condition()
        self._process = None
        self.running = False

    # -- speed control (called from HTTP threads) ---------------------------

    @property
    def speed(self):
        with self._changed:
            return self._speed

    def set_speed(self, speed):
        if speed not in SPEEDS:
            raise ValueError("unknown speed: " + repr(speed))
        with self._changed:
            self._speed = speed
            self._changed.notify_all()   # wake _wait_for_turn immediately
        self.hub.publish(json.dumps({"type": "control", "speed": speed}),
                         "control")

    def _wait_for_turn(self):
        """Block until the next step may be sent. Returns the speed in use."""
        with self._changed:
            while True:
                rate = SPEEDS[self._speed]
                if rate is None:                       # turbo: no waiting
                    return self._speed
                if rate == 0:                          # paused
                    self._changed.wait()
                    continue
                # wait() returns True if set_speed woke us: recompute delay.
                if not self._changed.wait(timeout=1.0 / rate):
                    return self._speed

    # -- main loop ---------------------------------------------------------

    def run(self):
        log("starting: " + " ".join(self.command))
        try:
            self._process = subprocess.Popen(
                self.command,
                stdout=subprocess.PIPE,
                text=True,
                bufsize=1,          # line buffered
            )
        except OSError as error:
            log("could not start the program: " + str(error))
            self.hub.publish(json.dumps({"type": "exit", "code": None}),
                             "exit")
            return

        self.running = True
        last_turbo_send = 0.0
        for raw in self._process.stdout:
            line = raw.strip()
            if not line:
                continue
            try:
                message = json.loads(line)
                kind = message.get("type")
            except (ValueError, AttributeError):
                log("ignored a line that is not JSON: " + line[:80])
                continue

            if kind == "step":
                # The last step of an episode (death or goal) is never dropped,
                # so the screen always shows how each episode ended.
                last_of_episode = message.get("status") != "RUNNING"
                if self._wait_for_turn() == "turbo" and not last_of_episode:
                    now = time.monotonic()
                    if now - last_turbo_send < 1.0 / TURBO_FPS:
                        continue                       # drop this frame
                    last_turbo_send = now

            self.hub.publish(line, kind)

        code = self._process.wait()
        self.running = False
        log("program finished with exit code %d" % code)
        self.hub.publish(json.dumps({"type": "exit", "code": code}), "exit")

    def stop(self):
        if self._process and self._process.poll() is None:
            self._process.terminate()


class Handler(SimpleHTTPRequestHandler):
    """Serves /events, /state and /control; everything else is a static file."""

    hub = None    # set in main()
    feed = None

    def do_GET(self):
        path = self.path.split("?", 1)[0]
        if path == "/events":
            self.stream_events()
        elif path == "/state":
            self.send_json({"speed": self.feed.speed,
                            "running": self.feed.running,
                            "clients": self.hub.count()})
        else:
            super().do_GET()           # frontend/index.html and friends

    def do_POST(self):
        if self.path.split("?", 1)[0] != "/control":
            self.send_error(HTTPStatus.NOT_FOUND)
            return
        length = int(self.headers.get("Content-Length") or 0)
        try:
            body = json.loads(self.rfile.read(length) or b"{}")
            self.feed.set_speed(body.get("speed"))
        except (ValueError, AttributeError) as error:
            self.send_json({"error": str(error)}, HTTPStatus.BAD_REQUEST)
            return
        self.send_json({"speed": self.feed.speed})

    def send_json(self, data, status=HTTPStatus.OK):
        payload = json.dumps(data).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def stream_events(self):
        self.send_response(HTTPStatus.OK)
        self.send_header("Content-Type", "text/event-stream")
        self.send_header("Cache-Control", "no-cache")
        self.send_header("Connection", "keep-alive")
        self.end_headers()

        client = self.hub.subscribe()
        try:
            # Tell the page the current speed so its buttons start right.
            self.write_event(json.dumps({"type": "control",
                                         "speed": self.feed.speed}))
            while True:
                try:
                    line = client.get(timeout=HEARTBEAT_SECONDS)
                except queue.Empty:
                    self.wfile.write(b": ping\n\n")
                    self.wfile.flush()
                    continue
                self.write_event(line)
        except (BrokenPipeError, ConnectionResetError):
            pass                        # the browser tab was closed
        finally:
            self.hub.unsubscribe(client)

    def write_event(self, line):
        # SSE format: "data: <text>" followed by a blank line.
        self.wfile.write(b"data: " + line.encode() + b"\n\n")
        self.wfile.flush()

    def log_message(self, format, *args):
        pass                            # keep the console quiet


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--cmd", default="./bin/survplay --watch",
                        help="program that prints the JSON lines")
    parser.add_argument("--host", default="127.0.0.1",
                        help="use 0.0.0.0 inside Docker")
    parser.add_argument("--port", type=int, default=8080)
    parser.add_argument("--speed", default="normal", choices=SPEEDS)
    parser.add_argument("--static", default=str(STATIC_DIR),
                        help="folder served at / (default: frontend/)")
    args = parser.parse_args()
    if not Path(args.static, "index.html").is_file():
        parser.error("no index.html in " + args.static)

    hub = Hub()
    feed = Feed(shlex.split(args.cmd), hub, args.speed)
    Handler.hub = hub
    Handler.feed = feed

    handler = partial(Handler, directory=args.static)
    server = ThreadingHTTPServer((args.host, args.port), handler)
    server.daemon_threads = True

    feed.start()
    log("open http://%s:%d" % (args.host, args.port))
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        log("stopping")
    finally:
        feed.stop()
        server.server_close()


if __name__ == "__main__":
    main()
