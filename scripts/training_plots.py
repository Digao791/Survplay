"""Charts for the per-episode CSV written by `survplay --train --csv`.

Each chart is one function, draw_<what it shows>(ax, d), so it can be read,
changed or removed on its own. `d` is a Data object holding the arrays every
panel needs. To add a chart: write a draw_ function and add it to PANELS.

`rows` are the dicts produced by analyze_training.load(). matplotlib and numpy
are imported only when a figure is drawn, so the table part of the analysis
works without them.
"""

INK, MUTED, GRID = "#191919", "#666666", "#e6e6e6"
BLUE, ORANGE, AQUA, GRAY = "#257de0", "#f47230", "#00b894", "#b8b8b8"


class Data:
    """Per-episode arrays shared by all panels."""

    def __init__(self, rows, size):
        import numpy as np
        self.np = np
        self.size = size                       # moving-average window
        self.x = np.array([r["episode"] for r in rows])
        self.won = np.array([r["won"] for r in rows])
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
        """Trailing mean over `size` episodes (partial at the start)."""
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
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except ImportError:
        print("matplotlib not installed: skipping the figure "
              "(pip install matplotlib)")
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