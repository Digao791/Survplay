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
    for i in range(0, rows, size):
        window = summarize(rows[i:i + size], states)
        if window["table_states"] is not None:
            states = window["table_States"]
        table.append(window)
    return table

def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("csv", type=Path, help="CSV with List of Episodes.")
    parser.add_argument("--window", type=int, default=100,
                            help="Sliding Window for episodes")
    parser.add_argument("--no-plot", action="store_true")
    args = parser.parse_args()

    rows = load(args.csv)
    table = intervals(rows, args.window)

if __name__ == "__main__":
    main()