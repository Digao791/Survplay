# Python bridge

`bridge/bridge.py` runs `survplay --watch`, paces its JSON lines and streams
them to the browser with Server-Sent Events. Standard library only
(Python 3.8+).

```bash
alr build
python3 bridge/bridge.py --static bridge/static
# open http://127.0.0.1:8080 for the plain test page
```

| option | default | |
|---|---|---|
| `--cmd` | `./bin/survplay --watch` | program that prints the JSON lines |
| `--host` | `127.0.0.1` | use `0.0.0.0` inside Docker |
| `--port` | `8080` | |
| `--speed` | `normal` | starting speed |
| `--static` | `frontend/` (current derived default; this directory is absent) | folder served at `/`; use `web/dist` for the React app or `bridge/static` for the plain test page |

## Endpoints

| method | path | |
|---|---|---|
| GET | `/events` | SSE stream. Each event is `data: <one JSON message>` |
| GET | `/state` | `{"speed": "normal", "running": true, "clients": 1}` |
| POST | `/control` | body `{"speed": "pause"}`; replies `{"speed": "pause"}`, or 400 |
| GET | anything else | static files from the folder selected by `--static`; for the React game screen, serve a Vite build from `web/dist` (see [frontend.md](frontend.md)) |

## Speeds

| speed | steps per second |
|---|---|
| `pause` | 0 (Ada blocks on its next write until resumed) |
| `slow` | 4 |
| `normal` | 16 |
| `fast` | 64 |
| `turbo` | unthrottled; at most 30 `step` messages/s reach the browser, the rest are dropped |

Only `step` messages are paced or dropped. `map`, `episode`, `done` and the `step` that ends an episode (`status` other than `RUNNING`) are always delivered.

## Messages

The stream carries every message in [protocol.md](protocol.md) plus two from the bridge:

| type | when | fields |
|---|---|---|
| `control` | on connect and whenever the speed changes | `speed` |
| `exit` | the program ended | `code` (exit code, `null` if it could not start) |

A browser that connects late first receives the last `map`, the last `step` and, if the program already ended, `exit`.

> [!IMPORTANT]
> The bridge implementation currently derives its default static directory
> as `frontend/` relative to the repository root. There is no `frontend/`
> directory in this repository: pass `--static web/dist` after building the
> React app, or pass `--static bridge/static` to use the plain test page.

Example with the built React frontend:

```bash
cd web
npm ci
npm run build
cd ..
alr build
python3 bridge/bridge.py --static web/dist
# open http://127.0.0.1:8080
```

```bash
curl -N http://127.0.0.1:8080/events
curl -X POST http://127.0.0.1:8080/control -d '{"speed":"fast"}'
```
