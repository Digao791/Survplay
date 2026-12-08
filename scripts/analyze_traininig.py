"""
Analyze a Survplay per-episode CSV (the file written by --csv).
"""

import argparse
import csv
import sys
from pathlib import Path
from training_plots import plot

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
        r["won"] = r["outcome"] == WIN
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