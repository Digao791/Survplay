import type { Action, EpisodeMessage, Message, Speed, StepMessage } from "@/types/protocol";
export type Change = Message["type"];
export type Facing = "north" | "south" | "east" | "west";
export const GOAL_DAYS = 100;

export class GameState {

  rows: string[] | null = null;              // map lines: "." ground, "#" rock, "F" food
  step: StepMessage | null = null;           // latest step message
  previous: StepMessage | null = null;       // the step before it, in the same episode
  episodes: EpisodeMessage[] = [];           // from `episode` messages
  speed: Speed | null = null;
  finished = false;                          // `done` arrived
  exitCode: number | null | undefined = undefined;   // set by `exit`

  // Applies one message. Returns what changed, for the caller to react to.
  apply(msg : Message) : Change | null {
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

const FACING: Partial<Record<Action, Facing>> = {
  MOVE_NORTH: "north", MOVE_SOUTH: "south", MOVE_EAST: "east", MOVE_WEST: "west",
};

export function facingOf(action: Action): Facing | null {
  return FACING[action] ?? null;
}

// True when a bush that had fruit before this step has none after it.
export function pickedFruit(step: StepMessage, previous: StepMessage | null) {
  return !!previous && previous.bushes.some((had, i) => had && !step.bushes[i]);
}

// Sentence for the "The player is" card.
export function describe(step : StepMessage | null, previous : StepMessage | null) {
  if (!step) return "-";
  if (step.status === "DEAD") return "Dead";
  if (step.status === "GOAL_REACHED") return "Celebrating";
  if (pickedFruit(step, previous)) return "Picking fruit";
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
