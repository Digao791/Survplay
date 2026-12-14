// Sprite sheets: each one is a PNG plus a JSON of frames,
// name -> [x, y, w, h] in sheet pixels.

import type { ThemeKey } from '@/lib/themes'

export const TILE = 16

interface Animation { frames: string[]; durations: number[] }

// Frame lists and how long each frame stays, in seconds.
// 'walk' animations are stretched over one move instead (no durations).
export const ANIMATIONS: Record<string, Animation> = {
  idle_south: { frames: ['hero_south_0', 'hero_south_1'], durations: [2.4, 0.15] },   // blink
  idle_north: { frames: ['hero_north_0'], durations: [1] },
  idle_east:  { frames: ['hero_east_0'], durations: [1] },
  walk_south: { frames: ['hero_south_walk_0', 'hero_south_0', 'hero_south_walk_1', 'hero_south_0'], durations: [] },
  walk_north: { frames: ['hero_north_walk_0', 'hero_north_0', 'hero_north_walk_1', 'hero_north_0'], durations: [] },
  walk_east:  { frames: ['hero_east_walk_0', 'hero_east_walk_1'], durations: [] },
  eat:        { frames: ['hero_eat_0', 'hero_eat_1'], durations: [0.18, 0.18] },
  cheer:      { frames: ['hero_cheer_0', 'hero_cheer_1'], durations: [0.25, 0.25] },
  sparkle:    { frames: ['fx_sparkle_0', 'fx_sparkle_1'], durations: [0.12, 0.12] },
  campfire:   { frames: ['campfire_0', 'campfire_1', 'campfire_2'], durations: [0.14, 0.12, 0.16] },
  splash:     { frames: ['rain_splash_0', 'rain_splash_1', 'rain_splash_2'], durations: [0.06, 0.07, 0.08] },
}

type Box = [number, number, number, number]
interface SheetJson { image: string; frames: Record<string, Box> }

export class Atlas {
  image: HTMLImageElement
  frames: Record<string, Box>
  private cache = new Map<string, HTMLCanvasElement>()

  static async load(url: string): Promise<Atlas> {
    const meta = (await (await fetch(url)).json()) as SheetJson
    const image = new Image()
    image.src = new URL(meta.image, new URL(url, location.href)).href
    await image.decode()
    return new Atlas(image, meta.frames)
  }

  constructor(image: HTMLImageElement, frames: Record<string, Box>) {
    this.image = image
    this.frames = frames
  }

  size(name: string) {
    const f = this.frames[name]
    return { w: f[2], h: f[3] }
  }

  // Draws sprite `name` with its top-left corner at (x, y). flip mirrors it.
  draw(ctx: CanvasRenderingContext2D, name: string, x: number, y: number, flip = false): void {
    const box = this.frames[name]
    if (!box) throw new Error('unknown sprite: ' + name)
    const [sx, sy, w, h] = box
    x = Math.round(x)
    y = Math.round(y)
    if (!flip) {
      ctx.drawImage(this.image, sx, sy, w, h, x, y, w, h)
      return
    }
    ctx.save()
    ctx.translate(x + w, y)
    ctx.scale(-1, 1)
    ctx.drawImage(this.image, sx, sy, w, h, 0, 0, w, h)
    ctx.restore()
  }

  // A canvas with just this sprite, optionally painted in one flat colour.
  canvas(name: string, colour: string | null = null): HTMLCanvasElement {
    const key = name + '|' + colour
    const cached = this.cache.get(key)
    if (cached) return cached
    const { w, h } = this.size(name)
    const c = document.createElement('canvas')
    c.width = w
    c.height = h
    const ctx = c.getContext('2d')!
    this.draw(ctx, name, 0, 0)
    if (colour) {
      ctx.globalCompositeOperation = 'source-in'
      ctx.fillStyle = colour
      ctx.fillRect(0, 0, w, h)
    }
    this.cache.set(key, c)
    return c
  }
}

// Frame of a timed animation at time t (seconds), looping.
export function frameAt(animation: string, t: number): string {
  const { frames, durations } = ANIMATIONS[animation]
  const total = durations.reduce((a, b) => a + b, 0)
  let rest = ((t % total) + total) % total
  for (let i = 0; i < frames.length; i++) {
    if (rest < durations[i]) return frames[i]
    rest -= durations[i]
  }
  return frames[frames.length - 1]
}

// Frame of a walk animation at progress k (0..1) through one move.
export function frameAtProgress(animation: string, k: number): string {
  const { frames } = ANIMATIONS[animation]
  return frames[Math.min(frames.length - 1, Math.floor(k * frames.length))]
}

export interface Sprites { common: Atlas; themes: Record<ThemeKey, Atlas> }

// Loads the common sheet and one sheet per theme.
export async function loadSprites(themes: ThemeKey[]): Promise<Sprites> {
  const base = import.meta.env.BASE_URL + 'sprites/'
  const [common, ...sheets] = await Promise.all([
    Atlas.load(base + 'common.json'),
    ...themes.map((t) => Atlas.load(base + t + '.json')),
  ])
  return { common, themes: Object.fromEntries(themes.map((t, i) => [t, sheets[i]])) as Record<ThemeKey, Atlas> }
}