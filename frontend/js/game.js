// Turns the bridge messages (docs/protocol.md, docs/bridge.md) into the state
// the screen needs. No drawing here, so it is easy to test.

export const GOAL_DAYS = 100;

export class GameState {
  constructor() {
    this.rows = null;          // map lines: "." ground, "#" rock, "F" food
    this.step = null;          // latest step message
    this.previous = null;      // the step before it, in the same episode
    this.episodes = [];        // {episode, outcome, end_day, reward}, from `episode` messages
    this.speed = null;
    this.finished = false;     // `done` arrived
    this.exitCode = undefined; // set by `exit`
  }

  // Applies one message. Returns what changed, for the caller to react to.
  apply(msg) {
    switch (msg.type) {
      case "map":
        if (this.exitCode !== undefined) {        // a new run after the old one ended
          this.episodes = [];
          this.finished = false;
          this.exitCode = undefined;
        }
        this.rows = msg.rows;
        this.step = this.previous = null;
        return "map";
      case "step":
        // A new episode starts at the spawn point: no walking from the old spot.
        this.previous = this.step && this.step.episode === msg.episode ? this.step : null;
        this.step = msg;
        return "step";
      case "episode":
        // A late page gets the cached last step again; ignore repeated episodes.
        if (!this.episodes.length || this.episodes[this.episodes.length - 1].episode < msg.episode) {
          this.episodes.push(msg);
        }
        return "episode";
      case "control":
        this.speed = msg.speed;
        return "control";
      case "done":
        this.finished = true;
        return "done";
      case "exit":
        this.exitCode = msg.code;
        return "exit";
      default:
        return null;                               // unknown types are ignored
    }
  }

  get columns() { return this.rows ? Math.max(...this.rows.map((r) => r.length)) : 0; }

  stats() {
    const days = this.episodes.map((e) => e.end_day);
    const last10 = days.slice(-10);
    const current = this.step ? this.step.day : 0;
    return {
      best: Math.max(0, current, ...days),
      average: last10.length ? Math.round(last10.reduce((a, b) => a + b, 0) / last10.length) : 0,
      wins: this.episodes.filter((e) => e.outcome === "GOAL_REACHED").length,
      deaths: this.episodes.filter((e) => e.outcome === "DEAD").length,
      lastReward: this.episodes.length ? this.episodes[this.episodes.length - 1].reward : null,
    };
  }
}

// Direction of a move action, as [d_row, d_col] (rows grow southwards).
export const MOVES = {
  MOVE_NORTH: [-1, 0], MOVE_SOUTH: [1, 0], MOVE_EAST: [0, 1], MOVE_WEST: [0, -1],
};

export function facingOf(action) {
  return { MOVE_NORTH: "north", MOVE_SOUTH: "south", MOVE_EAST: "east", MOVE_WEST: "west" }[action] || null;
}

// Sentence for the "The player is" card.
export function describe(step, previous) {
  if (!step) return "-";
  if (step.status === "DEAD") return "Dead";
  if (step.status === "GOAL_REACHED") return "Celebrating";
  if (previous && previous.map_food && !step.map_food) return "Picking fruit";
  switch (step.action) {
    case "EAT": return previous && previous.hunger < 30 ? "Eating without hunger" : "Eating";
    case "WAIT": return "Waiting";
    default: {
      const dir = facingOf(step.action);
      const moved = !previous || previous.row !== step.row || previous.col !== step.col;
      return dir ? (moved ? "Walking " : "Bumping ") + dir : step.action;
    }
  }
}
