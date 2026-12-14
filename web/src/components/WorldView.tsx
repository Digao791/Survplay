import { useEffect, useRef } from 'react'
import type { RefObject } from 'react'
import type { Sprites } from '@/lib/atlas'
import type { ThemeKey } from '@/lib/themes'
import { World } from '@/lib/world'

interface Props {
  sprites: Sprites | null
  theme: ThemeKey
  raining: boolean
  worldRef: RefObject<World | null>
  rows: string[] | null
  banner: string | null
}

// The canvas with the map. The World object draws every animation frame;
// React only hands it the map, the theme and the weather.
export default function WorldView({ sprites, theme, raining, worldRef, rows, banner }: Props) {
  const canvas = useRef<HTMLCanvasElement>(null)
  const box = useRef<HTMLDivElement>(null)
  const fit = () => {
    const world = worldRef.current
    if (world && box.current) {
      const r = box.current.getBoundingClientRect()
      world.fit(r.width, r.height)
    }
  }

  useEffect(() => {
    if (!sprites || !canvas.current || !box.current) return
    const world = new World(canvas.current, sprites)
    worldRef.current = world
    let frame = requestAnimationFrame(function tick() {
      world.draw(performance.now() / 1000)
      frame = requestAnimationFrame(tick)
    })
    const observer = new ResizeObserver(() => {
      const r = box.current!.getBoundingClientRect()
      world.fit(r.width, r.height)
    })
    observer.observe(box.current)
    return () => {
      cancelAnimationFrame(frame)
      observer.disconnect()
      worldRef.current = null
    }
  }, [sprites, worldRef])

  // A map that arrived before the sprites finished loading.
  useEffect(() => {
    const world = worldRef.current
    if (world && rows && world.rows !== rows) world.setMap(rows)
    fit()
  })

  useEffect(() => {
    worldRef.current?.setTheme(theme)
  }, [theme, sprites, worldRef])
  useEffect(() => {
    worldRef.current?.setWeather(raining)
  }, [raining, sprites, worldRef])

  return (
    <div className="screen" ref={box}>
      <canvas ref={canvas} aria-label="The map: a clearing with the player" />
      {!rows && <p className="waiting">{sprites ? 'Waiting for the map…' : 'Loading sprites…'}</p>}
      {banner && <div className="banner">{banner}</div>}
    </div>
  )
}