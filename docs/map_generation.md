# Map generation

Survplay can build a 12 x 12 map from a number, the **map seed**, instead of
the fixed `Layout`. The same seed always builds the same map, on any machine
and any compiler. The default configuration uses generated maps and
`Map_Seed = 10`.

## Settings

Everything lives in `src/settings/game_config.ads`:

| Constant | Meaning |
| --- | --- |
| `Map_Mode` | `Fixed_Layout` uses `Layout`; `Generated` builds the map from `Map_Seed` |
| `Map_Seed` | The map seed. It is separate from `Seed`, which drives training |
| `Min_Rocks` / `Max_Rocks` | Inclusive range for generated rock count |
| `Min_Bushes` / `Max_Bushes` | Inclusive range for generated bush count |
| `Food_Regrow_Days` | Days until a collected bush bears fruit again |

There is one map per run, built when the `Grid` package is elaborated, before
the main program starts. Every episode plays on the same map, because the
Q-table learns exact positions.

A `pragma Compile_Time_Error` makes the build fail when
`Max_Rocks + Max_Bushes` does not fit in the free tiles
(`Grid_Rows * Grid_Columns - 5`). An impossible map therefore never compiles.

## What a seed is

A computer does not draw random numbers. It runs a **pseudo random number
generator (PRNG)**: a fixed formula that turns a number (the *state*) into the
next one. The seed is only the first state:

```
seed 42 -> state -> next -> next -> next ...   (always the same sequence)
```

Generating a map means **reading that sequence in a fixed order**: the first
number picks a row, the second a column, and so on. The same seed and the same
order always give the same map. So a seed is not the map itself. It is the
recipe to rebuild the map.

One consequence: if a new draw is added in the middle of the order, every
later number moves and the same seed builds a different map. For example,
placing the food before the rocks would do this, and so would adding a house
later. Games such as Minecraft avoid it by giving each layer its own derived
seed (`seed + salt`).

## The generator: `Map_Random` (xorshift32)

`src/simulation/map/map_random.ads` / `.adb`

We use our own generator because `Ada.Numerics.Discrete_Random` is not
required to give the same numbers on every compiler or version. The same
`Map_Seed` could then build a different map elsewhere.

### Next number

The state is a 32-bit unsigned number (`Interfaces.Unsigned_32`, a modular
type that wraps around instead of overflowing). Each call mixes the state with
shifted copies of itself:

```
x := x xor (x << 13)
x := x xor (x >> 17)
x := x xor (x << 5)
```

**Where the math comes from.** This is George Marsaglia's *xorshift*
generator (*Xorshift RNGs*, Journal of Statistical Software, 2003). Shifting
and XOR are linear operations on the 32 bits, seen as a vector over GF(2),
the field with only 0 and 1. A full step is therefore a 32×32 matrix `T`.
Marsaglia searched for shift triples where `T` has the largest possible order.
With **(13, 17, 5)**, the generator visits **every** non-zero 32-bit value,
2³² − 1 of them, before it repeats.

The only bad state is **0**, because 0 xor 0 shifted is still 0 forever.

### Reset (seed → first state)

```
state := seed xor 16#9E37_79B9#      (and if that is 0, use 16#9E37_79B9#)
```

`16#9E37_79B9#` is 2³² divided by the golden ratio φ ≈ 1.618, rounded. It is
a classic constant from multiplicative hashing (Knuth, *The Art of Computer
Programming*, vol. 3). It has bits spread "irregularly", and we use it for two
reasons:

- seed 0 does not become the forbidden state 0;
- small seeds (1, 2, 3...) do not start from almost identical states.

### A number in a range: `Between (Low, High)`

```
Low + (Next mod (High - Low + 1))
```

`mod` folds the 32-bit number into `0 .. Count - 1`. This has a tiny **bias**:
2³² is not a multiple of 5, so one value of `1 .. 5` appears once more every
858,993,459 numbers. That is about 1 in a billion, which does not matter for
a map. A `Post` contract guarantees the result is inside `Low .. High`.

## Building the map: `Grid.Generate (Seed)`

`src/simulation/map/grid.adb`

The map is built in **layers**, always in the same order:

1. Reset the generator with the seed.
2. Fill the whole map with ground.
3. Draw a rock count in `Min_Rocks .. Max_Rocks` and place that many rocks.
4. Draw a bush count in `Min_Bushes .. Max_Bushes` and place that many bushes.

### Reserved tiles

The start and its 4 neighbours always stay ground, so two rocks can never wall
the player in. "Neighbour" uses the **Manhattan distance**:

```
|row - start_row| + |column - start_column| <= 1
```

Distance 0 is the start, and distance 1 is the 4 tiles up, down, left and
right. Diagonals are at distance 2, so they stay free. One formula works for
any start, including the edges, where some neighbours do not exist.

### Placing objects: rejection sampling

To place each object:

1. draw a row and a column with `Between`;
2. if that tile is reserved or already taken, **reject** it and draw again;
3. otherwise put the object there.

This always ends, because the compile-time check guarantees enough free
tiles. It is also fast. On the default 12×12 map, 139 tiles are outside the
reserved start area. The rejection loop continues until the requested objects
have each been placed.

## Fixed layout and tests

- `Grid.Load (Layout)` still loads a fixed map. It is used when
  `Map_Mode = Fixed_Layout`, and by the tests.
- `Grid.Row_Image (Row)` turns the current map back into text (`.`, `#`, `F`).
  `Watch_Mode` sends that text to the frontend in the `map` message, so the
  screen always shows the map the agent really plays on.
- The test suite loads a fixed layout before running, because the rule tests
  need known rock and bush positions.
- Grid tests cover tile lookup and movement into boundaries or rocks.
- Survival tests cover collection and per-bush regrowth behavior.

## Known limits

- The generator only checks the start area. A bush could, in theory, be
  surrounded by rocks and unreachable.
- The generator only checks the start area. A bush or rock can make part of
  the map unreachable beyond the start-neighbour reservation.

## References

- G. Marsaglia, *Xorshift RNGs*, Journal of Statistical Software 8(14), 2003.
- D. E. Knuth, *The Art of Computer Programming*, vol. 3, section 6.4
  (multiplicative hashing and the golden ratio).
