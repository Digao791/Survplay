import { useEffect, useRef } from 'react'
import type { Sprites } from '@/lib/atlas'
import type { Speed } from '@/types/protocol'
import { bridgeApi } from '@/api/bridgeApi'
import SpriteIcon from '@/components/SpriteIcon'

const BUTTONS: [Speed, string, string][] = [
  ['pause', 'Pause', 'space'], ['slow', 'Slow', '1'], ['normal', 'Normal', '2'], ['fast', 'Fast', '3'], ['turbo', 'Turbo', '4'],
]
const KEYS: Record<string, Speed> = { '1': 'slow', '2': 'normal', '3': 'fast', '4': 'turbo' }

function request(speed: Speed) {
  bridgeApi.setSpeed(speed).catch((error) => console.error(error))
}

// Speed buttons. Space toggles pause (back to the last speed), 1 to 4 pick a speed.
export default function Controls({ speed, sprites }: { speed: Speed | null; sprites: Sprites | null }) {
  const current = useRef(speed)
  const resume = useRef<Speed>('normal')
  useEffect(() => { current.current = speed }, [speed])

  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      const target = event.target as HTMLElement
      if (target.closest('input, textarea, select') || event.metaKey || event.ctrlKey || event.altKey) return
      if (event.key === ' ') {
        event.preventDefault()
        if (current.current === 'pause') request(resume.current)
        else { resume.current = current.current || 'normal'; request('pause') }
      } else if (KEYS[event.key]) request(KEYS[event.key])
    }
    document.addEventListener('keydown', onKey)
    return () => document.removeEventListener('keydown', onKey)
  }, [])

  return (
    <div className="ctrl" role="group" aria-label="Speed (keys: space, 1 to 4)">
      {BUTTONS.map(([key, label, hint]) => (
        <button key={key} aria-pressed={speed === key} onClick={() => request(key)} title={`${label} (${hint})`}>
          <SpriteIcon sprites={sprites} name={'btn_' + key} /><span className="txt">{label}</span>
        </button>
      ))}
    </div>
  )
}
