import { useCallback, useEffect, useRef, useState } from 'react'
import { loadSprites } from '@/lib/atlas'
import type { Sprites } from '@/lib/atlas'
import { useBridge } from '@/hooks/useBridge'
import type { BridgeEvent } from '@/hooks/useBridge'
import { THEME_KEYS } from '@/lib/themes'
import type { World } from '@/lib/world'
import WorldView from '@/components/WorldView'

export default function App() {
  const [sprites, setSprites] = useState<Sprites | null>(null)
  const world = useRef<World | null>(null)

  useEffect(() => {
    loadSprites(THEME_KEYS).then(setSprites)
  }, [])

  // Steps go straight to the canvas, without waiting for React.
  const onEvent = useCallback<BridgeEvent>((change, state, seconds, now) => {
    const w = world.current
    if (!w) return
    if (change === 'map' && state.rows) w.setMap(state.rows)
    if (change === 'step' && state.step) w.onStep(state.step, state.previous, seconds, now)
  }, [])
  const { state, banner } = useBridge(onEvent)

  return (
    <div style={{ height: '90vh' }}>
      <WorldView sprites={sprites} theme="forest" raining={false} worldRef={world} rows={state.rows} banner={banner} />
    </div>
  )
}