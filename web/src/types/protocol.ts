export type Action = "WAIT" | "EAT" | "MOVE_NORTH" | "MOVE_SOUTH" | "MOVE_EAST" | "MOVE_WEST";
export type Status = "RUNNING" | "DEAD" | "GOAL_REACHED";
export type Speed = "pause" | "slow" | "normal" | "fast" | "turbo";

export interface MapMessage { type: "map"; rows: string[] }
export interface StepMessage {
  type: "step";
  episode: number; epsilon: number; day: number; tick: number;
  hunger: number; food: number; row: number; col: number;
  bushes: boolean[]; action: Action; exploring: boolean; reward: number; status: Status;
}
export interface EpisodeMessage { type: "episode"; episode: number; outcome: Status; end_day: number; reward: number }
export interface DoneMessage { type: "done"; episodes: number }
export interface ControlMessage { type: "control"; speed: Speed }
export interface ExitMessage { type: "exit"; code: number | null }

export type Message = MapMessage | StepMessage | EpisodeMessage | DoneMessage | ControlMessage | ExitMessage;
// Answers of the bridge's HTTP endpoints.
export interface BridgeState { speed: Speed; running: boolean; clients: number }
export interface ControlResponse { speed: Speed }
export type ConnectionStatus = 'open' | 'lost' | 'closed'