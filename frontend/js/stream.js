// Talks to the bridge (docs/bridge.md): GET /events (SSE) and POST /control.
// Paths are relative, so the page works wherever the bridge serves it.

export const SPEEDS = { pause: 0, slow: 4, normal: 16, fast: 64, turbo: 0 };   // steps/s; turbo is unpaced

// Seconds between two steps at a speed (0 for pause and turbo: no walk animation).
export function stepSeconds(speed) {
  const rate = SPEEDS[speed];
  return rate ? 1 / rate : 0;
}

// Opens the event stream. onMessage gets each parsed JSON message,
// onStatus gets "open", "lost" (the browser retries by itself) or "closed".
export function connect(onMessage, onStatus) {
  const source = new EventSource("events");
  source.onopen = () => onStatus("open");
  source.onerror = () => onStatus(source.readyState === EventSource.CLOSED ? "closed" : "lost");
  source.onmessage = (event) => {
    let msg;
    try {
      msg = JSON.parse(event.data);
    } catch {
      console.warn("not JSON:", event.data);
      return;
    }
    onMessage(msg);
  };
  return source;
}

export async function setSpeed(speed) {
  const response = await fetch("control", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ speed }),
  });
  if (!response.ok) throw new Error("bridge refused speed " + speed + ": " + response.status);
}
