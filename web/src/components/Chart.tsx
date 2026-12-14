import { useEffect, useRef, useState } from 'react'
import { GOAL_DAYS } from '@/lib/game'
import type { EpisodeMessage } from '@/types/protocol'

// Bars for the latest episodes, brighter when the player reached the goal.
export default function Chart({ episodes }: { episodes: EpisodeMessage[] }) {
  const ref = useRef<HTMLDivElement>(null)
  const [width, setWidth] = useState(300)
  useEffect(() => {
    const observer = new ResizeObserver(([e]) => setWidth(Math.max(120, Math.floor(e.contentRect.width))))
    observer.observe(ref.current!)
    return () => observer.disconnect()
  }, [])

  const H = 110, plotW = width - 30
  const n = Math.max(10, Math.min(60, Math.floor(width / 7)))
  const data = episodes.slice(-n)
  const top = Math.max(GOAL_DAYS, ...data.map((e) => e.end_day))
  const y = (v: number) => H - 16 - (H - 26) * v / top
  const bw = plotW / n

  return (
    <div className="fig" ref={ref}>
      <svg width={width} height={H + 4} role="img" aria-label="Days survived in the latest episodes">
        <line x1="0" x2={plotW} y1={y(GOAL_DAYS)} y2={y(GOAL_DAYS)} className="goal" strokeDasharray="4 4" />
        <text x={width - 26} y={y(GOAL_DAYS) + 5} className="goal-text">{GOAL_DAYS}</text>
        {data.map((e, i) => (
          <rect key={e.episode} x={i * bw + 1} y={y(e.end_day)} width={Math.max(1, bw - 2)} height={H - 16 - y(e.end_day)}
                className={e.outcome === 'GOAL_REACHED' ? 'win' : 'loss'}>
            <title>{`Episode ${e.episode}: day ${e.end_day}`}</title>
          </rect>
        ))}
        {data.length ? (
          <>
            <text x="0" y={H + 2} className="axis">ep. {data[0].episode}</text>
            <text x={plotW} y={H + 2} className="axis" textAnchor="end">ep. {data[data.length - 1].episode}</text>
          </>
        ) : <text x="0" y={H / 2} className="axis">no finished episode yet</text>}
      </svg>
    </div>
  )
}
