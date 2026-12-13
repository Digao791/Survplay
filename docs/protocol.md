# Live_Feed protocol

`survplay --watch` writes one JSON message per line to stdout. Anything that is not JSON goes to stderr.

| type | when | fields |
|---|---|---|
| `map` | once, at the start | `rows`: the lines of `Game_Config.Layout` (`.` ground, `#` rock, `F` food) |
| `step` | every decision | `episode`, `epsilon`, `day`, `tick` (hour 0–23), `hunger`, `food`, `row`, `col`, `map_food`, `action`, `exploring`, `reward`, `status` |
| `episode` | when the player dies or wins | `episode`, `outcome`, `end_day`, `reward` |
| `done` | at the end of training | `episodes` |

A `step` shows the state **after** the action (`Turn.After`). `row` and `col` are 1-based, as in `Grid`. `map_food` is `false` once the food on the map has been collected. In `--watch`, `epsilon` decreases linearly during training; in `--random`, it would be `1.0`. `exploring` is `true` when the action was random. `action`, `status` and `outcome` are the enum `'Image` (`WAIT`, `EAT`, `MOVE_NORTH`…, `RUNNING`, `DEAD`, `GOAL_REACHED`).

```json
{"type":"map","rows":["..#..",".F...",".....",".....","....."]}
{"type":"step","episode":1,"epsilon":0.2,"day":1,"tick":1,"hunger":0,"food":29,"row":1,"col":1,"map_food":true,"action":"WAIT","exploring":false,"reward":0,"status":"RUNNING"}
{"type":"episode","episode":1000,"outcome":"GOAL_REACHED","end_day":100,"reward":235}
{"type":"done","episodes":1000}
```
