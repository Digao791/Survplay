# Survplay

Survplay is an Ada survival simulation in which an agent learns to survive for
100 in-game days. The agent starts at a fixed grid position, manages hunger
and carried food, collects map resources, and chooses among waiting, eating,
and movement actions.

The project includes:

- A 12 x 12 generated grid with ground, rock, and regrowing food tiles
- Manual play and an automatic-player mode
- Tabular Q-learning across episodes
- Random and training experiment modes
- Per-episode console metrics and greedy-policy evaluations
- Optional CSV export and Python summaries/charts

## Quick Start

### Prerequisites

- [Alire](https://alire.ada.dev/) for the Ada toolchain and build
- Python 3 plus `matplotlib` and `numpy` for plotting optional training data

Install the Python dependencies with:

```bash
python -m pip install -r requirements.txt
```

### Build and Run

```bash
alr build
./bin/survplay
```

Running without arguments uses the automatic player. Survplay also supports:

| Command | Behavior |
| --- | --- |
| `./bin/survplay --manual` | Interactive play |
| `./bin/survplay --random` | Run the random-action baseline |
| `./bin/survplay --train` | Train a tabular Q-learning agent |
| `./bin/survplay --train --csv` | Train and export one row per episode |
| `./bin/survplay --watch` | Train while emitting JSON lines for the browser bridge |

For other arguments, Survplay prints its usage and exits with a failure status.

## Playing Manually

In manual mode, enter one action at each simulation tick:

| Key | Action |
| --- | --- |
| `r` | Wait |
| `e` | Eat |
| `d` | Move east |
| `s` | Move south |
| `w` | Move north |
| `a` | Move west |

> [!NOTE]
> The movement keys follow the labels printed by the application. A move into
> the map boundary or onto a rock has no position change.

## Simulation Rules

The default configuration is in
[`src/settings/game_config.ads`](src/settings/game_config.ads):

- A run starts on day 1 at row 5, column 5.
- Each day contains 24 simulation ticks.
- Hunger increases by 50 at the end of each day.
- Eating consumes one ration and removes 50 hunger.
- Hunger of 100 or more ends a run in `Dead`.
- Reaching day 100 ends a run in `Goal_Reached`.
- The player begins with 20 rations and can carry at most 50.
- Collecting a food bush adds 8 rations, subject to remaining capacity.
- Collected bushes regrow after 5 days.

By default, `Map_Mode` is `Generated`; `Map_Seed` is 10 and the generator
selects between 1 and 5 rocks and 1 and 5 food bushes. `Fixed_Layout` remains
available for tests and configuration. In all modes, `.` is ground, `#` is
rock, and `F` is food. At each tick,
`Survival.Step` applies the selected action, advances the tick, and after the
24th tick advances the day or terminates the run:

```ada
procedure Step (State : in out Game_State; Choice : Action) is
begin
   if State.Current_Status /= Running then
      return;
   end if;

   case Choice is
      when Wait => null;
      when Eat => Eat_Food (State);
      when Move_North => Move_Player (State, Grid.North);
      when Move_South => Move_Player (State, Grid.South);
      when Move_West  => Move_Player (State, Grid.West);
      when Move_East  => Move_Player (State, Grid.East);
   end case;

   if State.Current_Tick < Day_Tick'Last then
      State.Current_Tick := State.Current_Tick + 1;
      return;
   end if;

   -- End-of-day hunger and status handling continues here.
end Step;
```

The full implementation is in
[`src/simulation/survival.adb`](src/simulation/survival.adb).

## Architecture

```mermaid
flowchart LR
    CLI["survplay.adb entry point"] --> Player["Player actions"]
    CLI --> Experiments["Experiment runner"]
    CLI --> Watch["Live feed"]
    Watch --> Bridge["Python SSE bridge"]
    Bridge --> Frontend["Browser frontend"]
    Player --> Survival["Survival state machine"]
    Experiments --> Survival
    Experiments --> QLearning["Tabular Q-learning"]
    Experiments --> Experience["Observation and reward transitions"]
    Experience --> Survival
    Experiments --> Metrics["Training metrics"]
    Metrics --> Console["Console display"]
    Experiments --> CSV["CSV export"]
    CSV --> Analysis["Python CSV comparison"]
```

- [`src/survplay.adb`](src/survplay.adb) is the executable entry point and
  dispatches manual play and experiment modes.
- [`src/simulation/survival.ads`](src/simulation/survival.ads) and
  [`src/simulation/survival.adb`](src/simulation/survival.adb) own the run state,
  hunger, food, position, and action application.
- [`src/simulation/map/grid.adb`](src/simulation/map/grid.adb) generates the map,
  loads fixed layouts for tests, and rejects moves outside the grid or onto rock.
- [`src/control/player.adb`](src/control/player.adb) handles interactive input
  and the automatic eat-or-wait policy.
- [`src/learning/experience/`](src/learning/experience/) captures the
  before/after observation and transition reward for each action.
- [`src/learning/table/q_learning.adb`](src/learning/table/q_learning.adb)
  maintains the tabular Q-values and applies temporal-difference updates.
- [`src/learning/training/experiments.adb`](src/learning/training/experiments.adb) runs episodes,
  evaluates trained policies, and reports episode data.
- [`src/reporting/csv/csv_export.adb`](src/reporting/csv/csv_export.adb) writes
  per-episode CSV output.
- [`src/watch_mode.adb`](src/watch_mode.adb) emits live training state as JSON,
  while [`bridge/bridge.py`](bridge/bridge.py) serves it as Server-Sent Events
  to [`web/`](web/), the React/TypeScript browser frontend.
- [`scripts/compare_training.py`](scripts/compare_training.py) compares two
  training CSVs.

## Q-Learning

Each episode starts from the initial game state while a single Q-table carries
information across episodes. During training, the random exploration rate
decreases linearly from 0.2 to 0.005:

```math
Q(s,a) \leftarrow Q(s,a) + \alpha [R + \gamma \max_{a'}Q(s',a') - Q(s,a)]
```

The implementation uses a learning rate of 0.1 and a discount factor of 0.99.
Terminal transitions use the reward directly instead of bootstrapping from
future Q-values. A state key includes day, tick, hunger band, food stock,
position, and the fruit availability of every bush.

The randomized baseline does not update the Q-table. Training reports every 100
episodes by default and uses a greedy evaluation of the learned table. After
training, Survplay performs one final greedy evaluation and highlights
hunger-critical eat decisions on the console.

## Experiment Metrics

`--random` and `--train` run 1,000 episodes by default. The seed is 23.
The console reports episodes, wins, deaths, end day, reward, action shares,
random-choice share, Q-table growth, and temporal-difference errors.

During training, every 100 episodes Survplay runs an additional greedy
evaluation. The final training summary includes the number of table states and
the first greedy win, when one occurs.

## CSV Export

Use `--train --csv` to create
`results/training_seed23.csv` and `--random --csv` to create
`results/random_baseline_seed23.csv`.

The CSV contains:

- `episode`, `epsilon`, `outcome`, `end_day`, `reward`, and `steps`
- Counts for `wait`, `move_north`, `move_south`, `move_west`, `move_east`,
  and `eat`
- `random_steps`
- Training-only `new_states`, `td_avg`, and `td_end`

Training fields are left blank in random-baseline rows.

## Comparing Training Results

Compare a training CSV with another run:

```bash
python scripts/compare_training.py results/training_seed23.csv other_run.csv
```

To save one run as the default baseline for later comparisons:

```bash
python scripts/compare_training.py --set results/training_seed23.csv
python scripts/compare_training.py results/training_seed23.csv
```

The report summarizes wins, survival days, reward, and eat share for the final
100 episodes, and prints the difference from the baseline.

## Configuration

Most simulation constants live in
[`src/settings/game_config.ads`](src/settings/game_config.ads). They include:

| Area | Examples |
| --- | --- |
| World | 12 x 12 grid, start position, generated or fixed map |
| Survival | 100-day goal, tick count, hunger and food limits |
| Rewards | death, goal, day, pickup, and meal rewards |
| Q-learning | learning rate, discount, exploration bounds |
| Experiments | 1,000 episodes, seed 23, reporting interval |
| CSV | output directory |

The project build is defined by [`survplay.gpr`](survplay.gpr) and
[`alire.toml`](alire.toml). The executable is named `survplay`, and source
files are discovered recursively under `src/`.
