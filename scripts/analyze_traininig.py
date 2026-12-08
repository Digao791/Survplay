"""
Analyze a Survplay per-episode CSV (the file written by --csv).
"""

import argparse
import csv
import sys
from pathlib import Path

MOVES = ("move_north", "move_south", "move_west", "move_east")
WIN = "GOAL_REACHED"

def number(text):
    """CSV cell -> float, or None when the cell is empty (random baseline)."""
    return float(text) if text.strip() != "" else None

def parseValues(rows):
    for r in rows:
        for key in ("episode", "end_day", "reward", "steps", "wait", "eat",
                    "random_steps", *MOVES):
            r[key] = int(r[key])
        r["epsilon"] = float(r["epsilon"])
        for key in ("new_states", "td_avg", "td_end"):
            r[key] = number(r[key])
        r["move"] = sum(r[m] for m in MOVES)
    return rows

def load(path):
    with open(path, newline="") as handle:
        rows = list(csv.DictReader(handle))
    if not rows:
        sys.exit("f{path} : no episodes")

    return parseValues(rows)

def summarize(window, states_so_far):
    n = len(window)
    steps = sum(r["steps"] for r in window)
    learned = window[0]["new_states"] is not None
    out = {
        "first": window[0]["episode"],
        "last": window[-1]["episode"],
        "wins": sum(r["outcome"] == WIN for r in window),
        "avg_day": sum(r["end_day"] for r in window) / n,
        "avg_reward": sum(r["reward"] for r in window) / n,
        "random_pct": 100 * sum(r["random_steps"] for r in window) / steps,
        "wait_pct": 100 * sum(r["wait"] for r in window) / steps,
        "move_pct": 100 * sum(r["move"] for r in window) / steps,
        "eat_pct": 100 * sum(r["eat"] for r in window) / steps,
        "table_states": None, "new_per_1k": None, "td_avg": None, "td_end": None
    }

    out["win_rate_pct"] = 100 * out["wins"] / n
    if learned:
        new = int(sum(r["new_states"] for r in window))
        out["table_states"] = states_so_far + new
        out["new_per_1k"] = 1000 * new / steps
        weight = sum(r["steps"] - 1 for r in window)
        out["td_avg"] = sum(r["td_avg"] * (r["steps"] - 1) for r in window) / weight
        out["td_end"] = sum(r["td_end"] for r in window) / n

    return out

def intervals(rows, size):
    table, states = [], 0
    for i in range(0, len(rows), size):
        window = summarize(rows[i:i + size], states)
        if window["table_states"] is not None:
            states = window["table_states"]
        table.append(window)
    return table

def show(table):
    def cell(value, fmt):
        return fmt.format(value) if value is not None else "-"

    print("Episodes      | Wins | Win rate | Avg day | Avg reward | Random |"
          "  Wait |  Move |   Eat | States | New/1k | TD avg | End TD")

    for t in table:
        print(f"{t['first']:5d} - {t['last']:4d} | {t['wins']:4d} |"
            f" {t['win_rate_pct']:7.1f}% | {t['avg_day']:7.1f} |"
            f" {t['avg_reward']:10.1f} | {t['random_pct']:5.1f}% |"
            f" {t['wait_pct']:4.1f}% | {t['move_pct']:4.1f}% |"
            f" {t['eat_pct']:3.1f}% |"
            f" {cell(t['table_states'], '{:6d}'):>6} |"
            f" {cell(t['new_per_1k'], '{:6.1f}'):>6} |"
            f" {cell(t['td_avg'], '{:6.3f}'):>6} |"
            f" {cell(t['td_end'], '{:6.1f}'):>6}")

def save(table, path):
    columns = ["first", "last", "wins", "win_rate_pct", "avg_day", "avg_reward",
               "random_pct", "wait_pct", "move_pct", "eat_pct",
               "table_states", "new_per_1k", "td_avg", "td_end"]
    with open(path, 'w', newline="") as handle:
        writer = csv.writer(handle, lineterminator='\n')
        writer.writerow(columns)
        for t in table:
            writer.writerow(["" if t[c] is None else    
                    round(t[c], 4) if isinstance(t[c], float)
                     else t[c] for c in columns])

INK, MUTED, GRID = "#191919", "#666666", "#e6e6e6"
BLUE, ORANGE, AQUA, GRAY = "#257de0", "#f47230", "#00b894", "#b8b8b8"

class Data:

    def __init__(self, rows, size):
        import numpy as np
        self.np = np
        self.size = size
        self.x = np.array([r["episode"] for r in rows])
        self.won = np.array([r["outcome"] == WIN for r in rows])
        self.end_day = np.array([r["end_day"] for r in rows])
        self.reward = np.array([r["reward"] for r in rows])
        self.steps = np.array([r["steps"] for r in rows], float)
        self.actions = {key: np.array([r[key] for r in rows], float)
                        for key in ("wait", "move", "eat")}
        self.learned = rows[0]["new_states"] is not None
        if self.learned:
            self.new_states = np.array([r["new_states"] for r in rows])
            self.td_avg = np.array([r["td_avg"] for r in rows])
            self.td_end = np.array([r["td_end"] for r in rows])

    def trailing(self, values, weights=None):
        np = self.np
        v = np.asarray(values, dtype=float)
        w = np.ones_like(v) if weights is None else np.asarray(weights, float)
        top, bottom = np.cumsum(v * w), np.cumsum(w)
        lag = np.arange(len(v)) - self.size
        top = top - np.where(lag >= 0, top[np.maximum(lag, 0)], 0)
        bottom = bottom - np.where(lag >= 0, bottom[np.maximum(lag, 0)], 0)
        return top / bottom


def draw_final_day(ax, d):
    """The day each episode ended on; wins are the ones that reach day 100."""
    ax.set_title("Final day of each episode", loc="left")
    ax.scatter(d.x[~d.won], d.end_day[~d.won], s=5, color=GRAY,
               linewidths=0, label="died")
    if d.won.any():                            # no empty "won" legend entry
        ax.scatter(d.x[d.won], d.end_day[d.won], s=9, color=BLUE,
                   linewidths=0, label="won")
    ax.set_ylim(0, 105)
    ax.legend(frameon=False, loc="lower right", markerscale=2)
 
 
def draw_reward(ax, d):
    """Total reward of each episode, plus its moving average."""
    ax.set_title("Reward per episode and moving average", loc="left")
    ax.scatter(d.x, d.reward, s=4, color=GRAY, linewidths=0)
    ax.plot(d.x, d.trailing(d.reward), color=BLUE, linewidth=2)
 
 
def draw_actions(ax, d):
    """How the steps are split between Wait, Move (any direction) and Eat."""
    ax.set_title(f"Actions (% of steps, moving average of {d.size})", loc="left")
    ends = []                                  # (label y at the right edge, name)
    for key, color, label in (("wait", GRAY, "Wait"),
                              ("move", ORANGE, "Move"),
                              ("eat", AQUA, "Eat")):
        share = 100 * d.trailing(d.actions[key] / d.steps, d.steps)
        ax.plot(d.x, share, color=color, linewidth=2)
        ends.append([share[-1], label])
    # Direct labels at the line ends; push apart labels that would overlap
    # (e.g. Wait and Eat in the random baseline both end near 16.7%).
    ends.sort()
    low, high = ax.get_ylim()
    gap = 0.07 * (high - low)
    for i in range(1, len(ends)):
        ends[i][0] = max(ends[i][0], ends[i - 1][0] + gap)
    for y, label in ends:
        ax.annotate(label, (d.x[-1], y), xytext=(4, 0),
                    textcoords="offset points", va="center", color=INK,
                    annotation_clip=False)
 
 
def draw_table_size(ax, d):
    """Q-table size: new states are added until the table saturates."""
    ax.set_title("Q-table states (cumulative)", loc="left")
    ax.plot(d.x, d.np.cumsum(d.new_states), color=BLUE, linewidth=2)
 
 
def draw_td_avg(ax, d):
    """Mean |TD| over the non-final updates, weighted like the game's table."""
    ax.set_title(f"Mean |TD| on regular steps (moving average of {d.size})",
                 loc="left")
    ax.plot(d.x, d.trailing(d.td_avg, d.steps - 1), color=BLUE, linewidth=2)
 
 
def draw_td_end(ax, d):
    """|TD| of the final update: 100 * 0.9^k, k = earlier visits to that ending."""
    ax.set_title("|TD| of the final step (100 · 0.9^k, k = earlier visits)",
                 loc="left")
    ax.scatter(d.x, d.td_end, s=5, color=BLUE, linewidths=0, alpha=0.6)

 
# (function, needs learning data?) in the order they appear on the figure
PANELS = [
    (draw_final_day, False),
    (draw_reward, False),
    (draw_actions, False),
    (draw_table_size, True),
    (draw_td_avg, True),
    (draw_td_end, True),
]

def plot(rows, size, path):
    try:
        import matplotlib
        import matplotlib.pyplot as plt
        matplotlib.use("agg")
    except ImportError:
        print("Failed to import matplot. Make sure its already installed")
        return

    plt.rcParams.update({
        "font.size": 9, "axes.edgecolor": GRID, "axes.labelcolor": MUTED,
        "xtick.color": MUTED, "ytick.color": MUTED, "text.color": INK,
        "axes.spines.top": False, "axes.spines.right": False,
        "axes.grid": True, "grid.color": GRID, "grid.linewidth": 0.6,
        "axes.axisbelow": True,
    })

    data = Data(rows, size)
    draw = [fn for fn, needs_learning in PANELS
            if data.learned or not needs_learning]
    
    nrows = (len(draw) + 1) // 2
    fig, axes = plt.subplots(nrows, 2, figsize=(11, 3.0 * nrows),
                             sharex=True, squeeze=False)
    axes = axes.ravel()
    for ax, fn in zip(axes, draw):
        fn(ax, data)
    for ax in axes[len(draw):]:
        ax.set_visible(False)
    for ax in axes[-2:]:
        ax.set_xlabel("episode")
    fig.tight_layout()
    fig.savefig(path, dpi=140)
    print(f"figure: {path}")

def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("csv", type=Path, help="CSV with List of Episodes.")
    parser.add_argument("--window", type=int, default=100,
                            help="Sliding Window for episodes")
    parser.add_argument("--no-plot", action="store_true")
    args = parser.parse_args()

    rows = load(args.csv)
    table = intervals(rows, args.window)
    show(table)

    stem = args.csv.with_suffix("")
    save(table, Path(f"{stem}_intervals.csv"))
    print(f"table : {stem}_intervals.csv")

    if not args.no_plot:
        plot(rows, args.window, Path(f"{stem}.png"))

if __name__ == "__main__":
    main()