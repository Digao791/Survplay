"""Compare two Survplay training CSVs side by side.

Usage:
    python compare.py X.csv Y.csv     # compare X against Y
    python compare.py --set Y.csv     # save Y as the default baseline
    python compare.py X.csv           # compare X against the saved baseline

The baseline path is stored in compare_baseline.txt next to this script.
CSV columns used: episode, outcome, end_day, reward, eat, steps.
"""

import argparse
import csv
import sys
from pathlib import Path

WINDOW = 100
BASELINE_FILE = Path(__file__).resolve().with_name("compare_baseline.txt")


def load(path):
    with open(path, newline="") as f:
        rows = list(csv.DictReader(f))
    if not rows:
        sys.exit(f"{path}: no episodes")
    return rows


def mean(values):
    return sum(values) / len(values) if values else 0.0


def summary(rows):
    won = [r["outcome"] == "GOAL_REACHED" for r in rows]
    last = rows[-WINDOW:]
    first_win = next((r["episode"] for r, w in zip(rows, won) if w), None)
    steps = sum(int(r["steps"]) for r in rows)
    return {
        "episodes": len(rows),
        "wins": sum(won),
        f"win rate, last {WINDOW} (%)": 100 * mean(won[-WINDOW:]),
        "best day": max(int(r["end_day"]) for r in rows),
        f"mean day, last {WINDOW}": mean([int(r["end_day"]) for r in last]),
        "mean reward": mean([float(r["reward"]) for r in rows]),
        "first win (episode)": int(first_win) if first_win else None,
        "eat share (%)": 100 * sum(int(r["eat"]) for r in rows) / steps if steps else 0.0,
    }


def fmt(value):
    if value is None:
        return "-"
    return f"{value:.1f}" if isinstance(value, float) else str(value)


def compare(x_path, y_path):
    x, y = summary(load(x_path)), summary(load(y_path))
    nx, ny = Path(x_path).name, Path(y_path).name
    rows = [("metric", nx, ny, "change")]
    for key in x:
        a, b = x[key], y[key]
        change = "-" if a is None or b is None else f"{a - b:+.1f}"
        rows.append((key, fmt(a), fmt(b), change))
    widths = [max(len(r[i]) for r in rows) for i in range(4)]
    for r in rows:
        print(r[0].ljust(widths[0]), *(c.rjust(w) for c, w in zip(r[1:], widths[1:])), sep="   ")
    if x["episodes"] != y["episodes"]:
        print(f"\nwarning: different episode counts ({x['episodes']} vs. {y['episodes']})")


def main():
    parser = argparse.ArgumentParser(description="Compare two Survplay training CSVs.")
    parser.add_argument("x", nargs="?", help="CSV to evaluate")
    parser.add_argument("y", nargs="?", help="CSV to compare against (default: saved baseline)")
    parser.add_argument("--set", metavar="Y", help="save Y as the default baseline")
    args = parser.parse_args()

    if args.set:
        path = Path(args.set).resolve()
        if not path.is_file():
            sys.exit(f"{path}: file not found")
        BASELINE_FILE.write_text(str(path) + "\n")
        print(f"baseline set to {path}")
        if not args.x:
            return

    if not args.x:
        parser.error("give X (and Y, or set a baseline with --set)")

    y = args.y
    if y is None:
        if not BASELINE_FILE.exists():
            sys.exit("no baseline: pass Y or run with --set Y first")
        y = BASELINE_FILE.read_text().strip()

    compare(args.x, y)


if __name__ == "__main__":
    main()