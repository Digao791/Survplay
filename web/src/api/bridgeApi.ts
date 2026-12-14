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
// connection opens or drops, and returns a function that closes it.
//
// When the connection drops, the browser retries by itself, but only after a
// network error. If the server answers with an error instead (the Vite proxy
// answers 502 while the bridge is down), the browser gives up for good. So
// in that case we open a new EventSource ourselves, waiting 1 s, then 2 s,
// up to 3 s between tries.
const RETRY_FIRST = 1000
const RETRY_MAX = 3000

function subscribe(
  onMessage: (msg: Message) => void,
  onStatus: (status: ConnectionStatus) => void,
): () => void {
  let source: EventSource
  let timer = 0
  let wait = RETRY_FIRST

  const connect = () => {
    source = new EventSource('events')
    source.onopen = () => {
      wait = RETRY_FIRST
      onStatus('open')
    }
    source.onerror = () => {
      onStatus('lost')
      if (source.readyState !== EventSource.CLOSED) return   // the browser is retrying
      timer = window.setTimeout(connect, wait)
      wait = Math.min(wait * 2, RETRY_MAX)
    }
    source.onmessage = (event: MessageEvent<string>) => {
      try {
        onMessage(JSON.parse(event.data) as Message)
      } catch {
        console.warn('not JSON:', event.data)
      }
    }
  }

  connect()
  return () => {
    clearTimeout(timer)
    source.close()
  }
}

export const bridgeApi = {
  getState: () =>
    request<BridgeState>('state'),

  setSpeed: (speed: Speed) =>
    request<ControlResponse>('control', 'POST', { speed }),

  subscribe,
}
