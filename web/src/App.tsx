import { useCallback, useEffect, useRef, useState } from 'react'
import { loadSprites } from '@/lib/atlas'
import type { Sprites } from '@/lib/atlas'
import type { BridgeEvent } from '@/hooks/useBridge'
import { useBridge } from '@/hooks/useBridge'
import { THEME_KEYS, THEMES, WEATHER_MODES, isRainyDay } from '@/lib/themes'
import type { ThemeKey, WeatherMode } from '@/lib/themes'
import type { World } from '@/lib/world'
import WorldView from '@/components/WorldView'
import Hud from '@/components/Hud'
import Tape from '@/components/Tape'
import Controls from '@/components/Controls'
import ThemePicker from '@/components/ThemePicker'

// Theme and weather can come from the URL (?theme=snow&weather=on) or from
// the last visit.
function initial<T extends string>(key: string, allowed: readonly T[], fallback: T): T {
  const fromUrl = new URLSearchParams(location.search).get(key)
  if (allowed.includes(fromUrl as T)) return fromUrl as T
  const saved = localStorage.getItem('survplay.' + key)
  return allowed.includes(saved as T) ? (saved as T) : fallback
}

export default function App() {
  const [sprites, setSprites] = useState<Sprites | null>(null)
  const [error, setError] = useState<unknown>(null)
  const [theme, setTheme] = useState<ThemeKey>(() => initial('theme', THEME_KEYS, 'forest'))
  const [weather, setWeather] = useState<WeatherMode>(() => initial('weather', WEATHER_MODES, 'auto'))
  const world = useRef<World | null>(null)

  useEffect(() => { loadSprites(THEME_KEYS).then(setSprites, setError) }, [])
  useEffect(() => { localStorage.setItem('survplay.theme', theme); document.documentElement.dataset.theme = theme }, [theme])
  useEffect(() => { localStorage.setItem('survplay.weather', weather) }, [weather])

  // Steps go straight to the canvas, without waiting for React.
  const onEvent = useCallback<BridgeEvent>((change, state, seconds, now) => {
    const w = world.current
    if (!w) return
    if (change === 'map' && state.rows) w.setMap(state.rows)
    if (change === 'step' && state.step) w.onStep(state.step, state.previous, seconds, now)
  }, [])
  const { state, conn, banner, tape } = useBridge(onEvent)

  const snow = THEMES[theme].weather === 'snow'
  const raining = weather === 'on' || (weather === 'auto' && state.step != null && isRainyDay(state.step.day))

  if (error) return <p className="fatal">Could not load the sprites: {String(error)}</p>

  return (
    <div className="app">
      <header className="top">
        <h1>Survplay</h1>
        <ThemePicker theme={theme} onTheme={setTheme} weather={weather} onWeather={setWeather} snow={snow} />
        <p className="conn" data-state={conn.kind}>{conn.text}</p>
      </header>

      <main className="deck">
        <section className="stage">
          <WorldView sprites={sprites} theme={theme} raining={raining} worldRef={world} rows={state.rows} banner={banner} />
          <Tape items={tape} sprites={sprites} />
        </section>
        <aside className="side">
          <Hud state={state} sprites={sprites} raining={raining} snow={snow} />
          <Controls speed={state.speed} sprites={sprites} />
        </aside>
      </main>
    </div>
  )
}
