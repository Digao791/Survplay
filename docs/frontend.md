# Frontend

`frontend/` is the game screen: plain HTML, CSS and JavaScript modules, no
build step and no dependencies. The bridge serves it at `/` and the page
reads the same origin's `/events` and `/control` (see [bridge.md](bridge.md)).

```bash
python3 bridge/bridge.py --cmd "python3 bridge/fake_survplay.py"   # or the real ./bin/survplay --watch
# open http://127.0.0.1:8080          the game
# open http://127.0.0.1:8080/sprites.html   every sprite by name
```

Opening `index.html` straight from disk (`file://`) does not work: browsers
block JavaScript modules and `EventSource` there. Always go through the bridge.

## Files

| file | role |
|---|---|
| `index.html` | page layout: map on the left, HUD on the right |
| `css/style.css` | colours and layout (from the mock-up in `visao-final.html`) |
| `js/main.js` | entry point: loads sprites, opens the stream, wires buttons and keys |
| `js/stream.js` | `EventSource("events")` and `POST control` |
| `js/game.js` | turns messages into state and statistics; no drawing, easy to test |
| `js/renderer.js` | draws the map, hero, effects and night on the canvas |
| `js/hud.js` | the panel: day, hunger, rations, action, stats, chart |
| `js/sprites.js` | loads the sprite sheet; animation frames and timing (`ANIMATIONS`) |
| `sprites.html` | sprite viewer |
| `art/sprites.txt` | **source of all pixel art** (editable text) |
| `tools/build_sprites.py` | builds `assets/` from `art/sprites.txt` (Python standard library) |
| `assets/sprites.png`, `sprites.json`, `favicon.png` | generated; commit them so the page runs without building |

## How a step becomes a frame

1. `stream.js` parses each SSE message and hands it to `GameState.apply`.
2. For a `step`, `GameState` keeps the previous step of the same episode.
   A new episode has no previous step, so the hero appears at the spawn
   point instead of walking there.
3. `Renderer.onStep` records where the hero walks from and to. The walk
   lasts one step at the current speed (1/4 s at `slow`, 1/16 s at
   `normal`, none in `turbo`), capped at 0.35 s.
4. `requestAnimationFrame` calls `Renderer.draw` every frame: grass, rock,
   bush (with fruit while `map_food` is true), graves, hero, effects, then
   a dark blue layer whose strength follows `tick` (night at 0, noon at 12).

The canvas is drawn at native size (16 px per tile, 80 x 80 for the 5 x 5
map) and scaled by a whole number with `image-rendering: pixelated`, so
pixels stay square and sharp.

| state | what you see |
|---|---|
| `MOVE_*` | walk animation, facing that way (west is east mirrored) |
| `EAT` | eat animation |
| `WAIT` or a blocked move | idle (blinks when facing south) |
| `hunger >= 70` | red `!` bubble over the head |
| `exploring` (slow and normal) | small dice next to the hero |
| `map_food` turns false | sparkles on the bush, which loses its fruit |
| `status: DEAD` | grave for 1.6 s and a banner (not in turbo) |
| `status: GOAL_REACHED` | cheer animation and a banner (not in turbo) |

## Keys

Space pauses and resumes; 1 to 4 pick slow, normal, fast and turbo.

## Pixel art

All sprites are 16 x 16 and live in `art/sprites.txt` as grids of
characters, one character per pixel, with a palette at the top:

```
palette
.  transparent
k  #1b1420       outline
s  #f1c39a       skin
...
end

sprite hero_south_0
................
.....kkkkkk.....
....khhHHhhk....
```

To change a sprite, edit its grid and run

```bash
python3 frontend/tools/build_sprites.py
```

The script checks every row length and colour, then writes
`assets/sprites.png` (one row per `group`, 8 sprites wide),
`assets/sprites.json` (`name -> [x, y, w, h]`) and `assets/favicon.png`.
To add a sprite, add a `sprite <name>` block and draw it with
`atlas.draw(ctx, "<name>", x, y)`. To add an animation, add its frames
(`name_0`, `name_1`, ...) and an entry in `ANIMATIONS` in `js/sprites.js`.

To use a drawing program instead (Aseprite, LibreSprite, Piskel), edit
`assets/sprites.png` directly and keep each sprite in its cell; then stop
running the build script, or it will overwrite your PNG.

| group | sprites |
|---|---|
| tiles | `grass_0..2`, `rock`, `bush`, `bush_fruit`, `grave` |
| hero | `hero_south_0/1`, `hero_south_walk_0/1`, `hero_north_0`, `hero_north_walk_0/1`, `hero_east_0`, `hero_east_walk_0/1`, `hero_eat_0/1`, `hero_cheer_0/1` |
| fx | `fx_alert`, `fx_sparkle_0/1`, `fx_dice` |
| icons | `icon_food`, `icon_hunger`, `icon_sun`, `icon_moon`, `icon_trophy`, `icon_skull`, `icon_dice`, `icon_table` |
| buttons | `btn_pause`, `btn_slow`, `btn_normal`, `btn_fast`, `btn_turbo` |

The HUD icons are `<canvas class="icon" data-sprite="icon_food">` elements
painted from the same sheet, so a change in `sprites.txt` shows everywhere.

## Limits

- A page that opens in the middle of training gets the map and the last
  step, but not the earlier episodes, so the chart starts empty.
- The rations bar shows 33 pips (the most the fake emitter carries); it
  grows if `food` is higher.
