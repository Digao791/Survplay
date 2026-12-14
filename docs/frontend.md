# React Frontend

The browser game screen is implemented in [`web/`](../web/) with React 19,
TypeScript, and Vite. It connects to the Python bridge's relative `/events`,
`/state`, and `/control` endpoints (see [bridge.md](bridge.md)).

```bash
cd web
npm ci
npm run dev
# Vite opens a local development server and proxies bridge endpoints
```

The development proxy defaults to `http://127.0.0.1:8080`; set `BRIDGE` to
override it. Run the bridge in another terminal first:

```bash
alr build
python3 bridge/bridge.py --static bridge/static
cd web
BRIDGE=http://127.0.0.1:8080 npm run dev
```

For a static build:

```bash
cd web
npm run build
cd ..
python3 bridge/bridge.py --static web/dist
# open http://127.0.0.1:8080
```

## Component responsibilities

| file | responsibility |
|---|---|
| [`src/App.tsx`](../web/src/App.tsx) | loads sprites, owns theme/weather state, and composes the stage, HUD, tape, and controls |
| [`src/hooks/useBridge.ts`](../web/src/hooks/useBridge.ts) | opens the SSE stream, reconnects after loss or exit, and maintains connection and banner state |
| [`src/api/bridgeApi.ts`](../web/src/api/bridgeApi.ts) | performs relative `state`/`control` requests and parses SSE messages |
| [`src/lib/game.ts`](../web/src/lib/game.ts) | applies protocol messages to a single mutable `GameState` and derives episode statistics |
| [`src/lib/world.ts`](../web/src/lib/world.ts) | canvas world, sprite animation, movement, weather, and end-of-episode effects |
| [`src/components/WorldView.tsx`](../web/src/components/WorldView.tsx) | creates and resizes the canvas and forwards map/theme changes |
| [`src/components/Hud.tsx`](../web/src/components/Hud.tsx) | renders day, hunger, rations, action explanation, statistics, and chart |
| [`src/components/Controls.tsx`](../web/src/components/Controls.tsx) | sends bridge speed changes and handles the space/1–4 keyboard controls |
| [`src/lib/themes.ts`](../web/src/lib/themes.ts) | defines forest, desert, and snow themes plus deterministic rain/snow weather |
| [`src/lib/atlas.ts`](../web/src/lib/atlas.ts) | loads the JSON and PNG sprite atlases |
| [`src/types/protocol.ts`](../web/src/types/protocol.ts) | TypeScript shapes for live-feed and bridge messages |

## Rendering flow

```mermaid
flowchart LR
    SSE["Bridge /events SSE"] --> Bridge["bridgeApi.subscribe"]
    Bridge --> Hook["useBridge"]
    Hook --> State["GameState.apply"]
    State --> World["World.onStep"]
    State --> React["React panels"]
    World --> Canvas["Canvas animation"]
    React --> HUD["HUD and tape"]
```

`useBridge` applies each SSE message to `GameState`. Step changes are sent
directly to `World.onStep`, which animates movement without waiting for React,
while React re-renders panels at a maximum of once per animation frame.
`WorldView` owns the canvas lifecycle and resizes the drawing surface when the
stage changes.

The state transition is centralized in
[`src/lib/game.ts`](../web/src/lib/game.ts):

```typescript
case "step":
  this.previous = this.step && this.step.episode === msg.episode
    ? this.step
    : null;
  this.step = msg;
  return "step";
```

This keeps the previous step only when it belongs to the current episode,
which allows the world renderer to distinguish walking from an episode reset.

The HUD reports the best and most recent episode data, average end day across
the latest ten episode results, wins, deaths, epsilon, and the last reward.
The current player description distinguishes movement, blocked moves,
eating, waiting, map-food pickup, and end states.

## Themes and weather

Forest is the default theme. Desert and snow are alternate sprite/theme sets;
weather can use `auto`, `on`, or `off`. In `auto` mode, forest and desert use
deterministic rain on approximately one third of days, while snow uses snow.
Theme and weather choices are saved in `localStorage` and can also be supplied
through `?theme=<theme>&weather=<mode>` URL parameters.

## Speed and keyboard controls

Space pauses or resumes using the last non-pause speed. The `1`, `2`, `3`, and
`4` keys select slow, normal, fast, and turbo respectively. The selected speed
is requested from `POST /control` and is synchronized by bridge `control`
messages.

## Sprites

The atlas is stored at [`public/sprites/`](../web/public/sprites/). Theme atlas
metadata and images are loaded by `src/lib/atlas.ts`; the map and UI use the
same loaded sprite structures.

## Frontend commands

| command | purpose |
|---|---|
| `npm ci` | install dependencies from `package-lock.json` |
| `npm run dev` | start Vite with HMR and the bridge proxy |
| `npm run build` | type-check and create `dist/` |
| `npm run lint` | run Oxlint |
| `npm run test` | run Vitest once |
| `npm run preview` | serve a production build locally |
