import type {
  BridgeState,
  ConnectionStatus,
  ControlResponse,
  Message,
  Speed,
} from '@/types/protocol'

// Paths are relative (no leading "/"), so the page works wherever the
// bridge serves it.
async function request<T>(
  path: string,
  method = 'GET',
  body?: unknown,
): Promise<T> {
  const res = await fetch(path, {
    method,
    cache: 'no-store',
    ...(body !== undefined && {
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(body),
    }),
  })

  if (!res.ok) {
    const error = await res.json().catch(() => null)

    throw new Error(
      error?.error ?? `Bridge API: ${res.status}`,
    )
  }

  return res.json() as Promise<T>
}

// The event stream (SSE) is not a request/response, so it gets its own
// function: it calls onMessage for every JSON message and onStatus when the
// connection opens, drops (the browser retries by itself) or closes.
function subscribe(
  onMessage: (msg: Message) => void,
  onStatus: (status: ConnectionStatus) => void,
): EventSource {
  const source = new EventSource('events')
  source.onopen = () => onStatus('open')
  source.onerror = () =>
    onStatus(source.readyState === EventSource.CLOSED ? 'closed' : 'lost')
  source.onmessage = (event: MessageEvent<string>) => {
    try {
      onMessage(JSON.parse(event.data) as Message)
    } catch {
      console.warn('not JSON:', event.data)
    }
  }
  return source
}

export const bridgeApi = {
  getState: () =>
    request<BridgeState>('state'),

  setSpeed: (speed: Speed) =>
    request<ControlResponse>('control', 'POST', { speed }),

  subscribe,
}