// Connects to the bridge once and keeps the game state. Components re-render
// at most once per animation frame, however fast steps arrive.

import { useEffect, useRef, useState } from 'react'
import { GameState } from '@/lib/game'
import type { Change } from '@/lib/game'
import type { Action, ConnectionStatus, Message } from '@/types/protocol'
import { bridgeApi } from '@/api/bridgeApi'
import { stepSeconds } from '@/lib/speed'

const TAPE = 16   // decisions kept for the tape

export interface TapeItem { action: Action; random: boolean }
export interface Connection { kind: 'connecting' | 'open' | 'lost' | 'exit'; text: string }
export type BridgeEvent = (change: Change, state: GameState, seconds: number, now: number) => void

export function useBridge(onEvent: BridgeEvent) {
  // One GameState for the life of the page. It is mutated by the stream, so
  // a version counter tells React when to render again.
  const [state] = useState(() => new GameState())
  const handler = useRef(onEvent)
  const [tape, setTape] = useState<TapeItem[]>([])
  const [, setVersion] = useState(0)
  const [conn, setConn] = useState<Connection>({ kind: 'connecting', text: 'Connecting to the bridge…' })
  const [banner, setBanner] = useState<string | null>(null)

  useEffect(() => { handler.current = onEvent; }, [onEvent])

  useEffect(() => {
    let frame = 0
    let bannerTimer = 0
    const refresh = () => {
      if (!frame) frame = requestAnimationFrame(() => { frame = 0; setVersion((v) => v + 1); })
    }
    const show = (text: string, ms = 1600) => {
      setBanner(text)
      clearTimeout(bannerTimer)
      if (ms) bannerTimer = window.setTimeout(() => setBanner(null), ms)
    }
    let unsubscribe = () => {}
    let poll = 0

    const onMessage = (msg: Message) => {
      const change = state.apply(msg)
      const now = performance.now() / 1000
      if (change === 'map') setTape([])
      if (change === 'step' && state.step) {
        const step = state.step
        setTape((t) => [...t, { action: step.action, random: step.exploring }].slice(-TAPE))
        if (state.speed !== 'turbo') {
          if (step.status === 'DEAD') show(`Died on day ${step.day}`)
          if (step.status === 'GOAL_REACHED') show(`Survived ${step.day} days!`)
        }
      }
      if (msg.type === 'done') show(`Training finished: ${msg.episodes} episodes`, 0)
      if (msg.type === 'exit') {
        setConn({ kind: 'exit', text: msg.code === 0 ? 'Training program finished' : `Training program stopped (code ${msg.code})` })
        // Stop listening, or the browser would reconnect and get the end
        // again. Instead, ask the bridge every few seconds whether a new run
        // started (the bridge was restarted) and connect again when it has.
        unsubscribe()
        poll = window.setInterval(() => {
          bridgeApi.getState()
            .then((bridge) => {
              if (!bridge.running) return
              clearInterval(poll)
              connect()
            })
            .catch(() => {})   // the bridge is still down
        }, 3000)
      }
      if (change) {
        handler.current(change, state, stepSeconds(state.speed), now)
        refresh()
      }
    }

    const onStatus = (status: ConnectionStatus) => {
      if (status === 'open') setConn({ kind: 'open', text: 'Connected to the bridge' })
      else if (state.exitCode === undefined) setConn({ kind: 'lost', text: 'Waiting for the bridge…' })
    }

    const connect = () => { unsubscribe = bridgeApi.subscribe(onMessage, onStatus) }
    connect()

    return () => {
      unsubscribe()
      clearInterval(poll)
      cancelAnimationFrame(frame)
      clearTimeout(bannerTimer)
    }
  }, [state])

  return { state, conn, banner, tape }
}
