// Draws the map as a clearing in its landscape: ground everywhere, a ring of
// trees (cacti, pines) around the playable cells, a house and a campfire in
// the back, then rocks, food, hero, effects, night and weather.
//
// The canvas is drawn at native resolution (one tile = 16 pixels) and scaled
// by a whole number in CSS, so pixels stay square and sharp.

import { TILE, frameAt, frameAtProgress } from '@/lib/atlas'
import type { Atlas, Sprites } from '@/lib/atlas'
import { facingOf, pickedFruit } from '@/lib/game'
import type { Facing } from '@/lib/game'
import type { Action, Status, StepMessage } from '@/types/protocol'
import { THEMES, hash } from '@/lib/themes'
import type { ThemeKey } from '@/lib/themes'

const TOP = TILE                     // extra strip on top so the back row of trees shows
const GROUND = [0, 1, 0, 2, 0, 1, 3] // fixed pattern of the four ground tiles
const FIRE_LIGHT = [34, 22]          // outer and inner radius of the campfire light, pixels

// Everything that stands on the ground, outside the playable cells.
export interface Prop { sprite: string; x: number; base: number }   // x: centre, base: bottom row
export interface Scene { props: Prop[]; fire: { x: number; base: number } | null }

export function scenery(rows: number, cols: number): Scene {
  const props: Prop[] = []
  const house = cols >= 3 ? { col: cols, row: 0 } : null       // top right, two cells wide
  const fire = house ? { col: cols - 1, row: 0 } : null
  const taken = (r: number, c: number) =>
    (house && r >= -1 && r <= 0 && c >= house.col && c <= house.col + 1) ||
    (fire && r === fire.row && c === fire.col) || (fire && r === -1 && c === fire.col) || false
  for (let r = -1; r <= rows + 2; r++) {
    for (let c = -1; c <= cols + 2; c++) {
      const inMap = r >= 1 && r <= rows && c >= 1 && c <= cols
      if (inMap || taken(r, c)) continue
      const h = hash(r * 7 + 1, c * 13 + 5, 1)
      const outer = r < 0 || c < 0 || r > rows + 1 || c > cols + 1
      const kind = outer ? (h < 0.6 ? 'big' : 'small')
        : h < 0.55 ? 'big' : h < 0.8 ? 'small' : h < 0.92 ? 'mid' : 'low'
      props.push({
        sprite: 'border_' + kind,
        x: c * TILE + 8 + Math.round((hash(c, r, 2) - 0.5) * 6),     // centre
        base: r * TILE + 15 - Math.round(hash(r + 9, c, 2) * 4),   // never below its own cell
      })
    }
  }
  if (house) props.push({ sprite: 'house', x: house.col * TILE + 16, base: (house.row + 1) * TILE - 1 })
  return { props, fire: fire && { x: fire.col * TILE + 8, base: (fire.row + 1) * TILE - 1 } }
}

interface Cell { row: number; col: number }
interface Hero {
  from: Cell; to: Cell; facing: Facing; start: number; duration: number
  action: Action; status: Status; hunger: number; exploring: boolean; tick: number
  bushes: boolean[]; stepSeconds: number
}
interface Effect { animation: string; row: number; col: number; until: number }
interface Grave { row: number; col: number; until: number }
interface Drop { x: number; y: number; land: number; vx: number; vy: number; f: number; p: number; sprite: string }
interface Splash { x: number; y: number; t0: number }
interface Item { atlas: Atlas; sprite: string; x: number; base: number; flip?: boolean }
interface HeroItem extends Item { dead: boolean; left: number; top: number }

export class World {
  canvas: HTMLCanvasElement
  ctx: CanvasRenderingContext2D
  sprites: Sprites
  theme: ThemeKey = 'forest'
  rows: string[] | null = null
  cols = 0
  scene: Scene = { props: [], fire: null }
  hero: Hero | null = null
  effects: Effect[] = []
  graves: Grave[] = []
  weather = false               // is it raining (or snowing) now
  drops: Drop[] = []
  splashes: Splash[] = []
  lastFrame = 0
  night: HTMLCanvasElement

  constructor(canvas: HTMLCanvasElement, sprites: Sprites) {
    this.canvas = canvas
    this.ctx = canvas.getContext('2d')!
    this.sprites = sprites
    this.night = document.createElement('canvas')
  }

  setTheme(theme: ThemeKey) {
    this.theme = theme
    this.drops = []
    this.splashes = []
  }

  setWeather(on: boolean) {
    this.weather = on
  }

  setMap(rows: string[]) {
    this.rows = rows
    this.cols = Math.max(...rows.map((r) => r.length))
    this.canvas.width = this.night.width = (this.cols + 2) * TILE
    this.canvas.height = this.night.height = (rows.length + 2) * TILE + TOP
    const scene = scenery(rows.length, this.cols)     // scenery() works in map pixels; shift by TOP
    this.scene = {
      props: scene.props.map((q) => ({ ...q, base: q.base + TOP })),
      fire: scene.fire && { ...scene.fire, base: scene.fire.base + TOP },
    }
    this.hero = null
    this.effects = []
    this.graves = []
  }

  // Scales the canvas by the largest whole number that fits in the box (CSS pixels).
  fit(width: number, height: number) {
    if (!this.rows) return
    const dpr = window.devicePixelRatio || 1
    const scale = Math.max(1, Math.floor(Math.min(width * dpr / this.canvas.width, height * dpr / this.canvas.height)))
    this.canvas.style.width = (this.canvas.width * scale / dpr) + 'px'
    this.canvas.style.height = (this.canvas.height * scale / dpr) + 'px'
  }

  // Called for every step message. `seconds` is how long until the next step
  // (0 in turbo), so the walk takes exactly one step.
  onStep(step: StepMessage, previous: StepMessage | null, seconds: number, now: number) {
    const from = previous ? { row: previous.row, col: previous.col } : { row: step.row, col: step.col }
    const facing: Facing = facingOf(step.action) || (this.hero && this.hero.facing) || 'south'
    const moved = from.row !== step.row || from.col !== step.col
    this.hero = {
      from, to: { row: step.row, col: step.col }, facing,
      start: now, duration: moved ? Math.min(seconds, 0.35) : 0,
      action: step.action, status: step.status, hunger: step.hunger,
      exploring: step.exploring, tick: step.tick, bushes: step.bushes,
      stepSeconds: seconds,
    }
    if (pickedFruit(step, previous)) {
      this.effects.push({ animation: 'sparkle', row: step.row, col: step.col, until: now + 0.8 })
    }
    if (step.status === 'DEAD') this.graves.push({ row: step.row, col: step.col, until: now + 1.6 })
  }

  // Top-left pixel of a cell (row/col are 1-based map cells; 0 is the border).
  at(row: number, col: number): [number, number] {
    return [col * TILE, row * TILE + TOP]
  }

    draw(now: number) {
    if (!this.rows) return
    const dt = Math.min(0.1, this.lastFrame ? now - this.lastFrame : 0)
    this.lastFrame = now
    const { ctx } = this
    const art = this.sprites.themes[this.theme]
    const common = this.sprites.common
    ctx.clearRect(0, 0, this.canvas.width, this.canvas.height)

    // Ground everywhere: the map is a clearing in the landscape.
    for (let r = -1; r <= this.rows.length + 1; r++) {
      for (let c = 0; c <= this.cols + 1; c++) {
        art.draw(ctx, 'grass_' + GROUND[((r + 7) * 5 + c * 3) % 7], ...this.at(r, c))
      }
    }

    // Everything standing on the ground, back to front.
    const items: Item[] = this.scene.props.map((p) => ({ ...p, atlas: art }))
    if (this.scene.fire) items.push({ ...this.scene.fire, atlas: common, sprite: frameAt('campfire', now) })
    const bushes = this.hero ? this.hero.bushes : []
    let bush = 0
    this.rows.forEach((line, r) => {
      for (let c = 0; c < line.length; c++) {
        const [x, y] = this.at(r + 1, c + 1)
        if (line[c] === '#') items.push({ atlas: art, sprite: 'rock', x: x + 8, base: y + 15 })
        if (line[c] === 'F') {
          const hasFruit = bushes[bush++] ?? true
          items.push({ atlas: art, sprite: hasFruit ? 'bush_fruit' : 'bush', x: x + 8, base: y + 15 })
        }
      }
    })
    this.graves = this.graves.filter((g) => g.until > now)
    this.graves.forEach((g) => {
      const [x, y] = this.at(g.row, g.col)
      items.push({ atlas: art, sprite: 'grave', x: x + 8, base: y + 15 })
    })
    const hero = this.hero && this.heroSprite(now)
    if (hero) items.push(hero)
    items.sort((a, b) => a.base - b.base || a.x - b.x)
    for (const it of items) {
      const { w, h } = it.atlas.size(it.sprite)
      it.atlas.draw(ctx, it.sprite, it.x - Math.floor(w / 2), it.base + 1 - h, it.flip)
    }

    if (hero && !hero.dead) this.drawBubbles(hero, now)
    this.effects = this.effects.filter((e) => e.until > now)
    this.effects.forEach((e) => common.draw(ctx, frameAt(e.animation, now), ...this.at(e.row, e.col)))
    this.drawNight()
    this.drawWeather(now, dt)
  }

    heroSprite(now: number): HeroItem | null {
    const hero = this.hero
    if (!hero) return null
    const art = this.sprites.themes[this.theme]
    const common = this.sprites.common
    const k = hero.duration > 0 ? Math.min(1, (now - hero.start) / hero.duration) : 1
    const row = hero.from.row + (hero.to.row - hero.from.row) * k
    const col = hero.from.col + (hero.to.col - hero.from.col) * k
    const [x, y] = this.at(row, col)
    if (hero.status === 'DEAD') return { atlas: art, sprite: 'grave', x: x + 8, base: y + 15, dead: true, left: x, top: y }
    const side = hero.facing === 'east' || hero.facing === 'west' ? 'east' : hero.facing
    let sprite: string
    if (hero.status === 'GOAL_REACHED') sprite = frameAt('cheer', now)
    else if (k < 1) sprite = frameAtProgress('walk_' + side, k)
    else if (hero.action === 'EAT') sprite = frameAt('eat', now - hero.start)
    else sprite = frameAt('idle_' + side, now)
    return { atlas: common, sprite, x: x + 8, base: y + 15.5, flip: hero.facing === 'west', dead: false, left: x, top: y }
  }

  drawBubbles(h: HeroItem, now: number) {
    const common = this.sprites.common
    if (!this.hero) return
    if (this.hero.hunger >= 70) common.draw(this.ctx, 'fx_alert', h.left, h.top - 10 + Math.round(Math.sin(now * 6)))
    if (this.hero.exploring && this.hero.stepSeconds >= 1 / 20) common.draw(this.ctx, 'fx_dice', h.left, h.top)
  }

    // Darkens the clearing at night (tick 12 is noon, tick 0 midnight). The
  // campfire keeps two stepped rings of light, so the edge stays pixel art.
  drawNight() {
    if (!this.hero) return
    const light = (1 - Math.cos(2 * Math.PI * this.hero.tick / 24)) / 2
    const dark = 0.62 * (1 - light) ** 1.4
    if (dark < 0.02) return
    const n = this.night.getContext('2d')!
    n.globalCompositeOperation = 'source-over'
    n.clearRect(0, 0, this.night.width, this.night.height)
    n.fillStyle = `rgba(${THEMES[this.theme].night}, ${dark.toFixed(3)})`
    n.fillRect(0, 0, this.night.width, this.night.height)
    n.globalCompositeOperation = 'destination-out'
    const fire = this.scene.fire
    if (fire) {
      FIRE_LIGHT.forEach((radius, i) => {
        n.fillStyle = `rgba(0, 0, 0, ${i === 0 ? 0.45 : 0.8})`
        pixelDisc(n, fire.x, fire.base - 4, radius)
      })
    }
    this.ctx.drawImage(this.night, 0, 0)
  }

  // Rain: thin drops falling at a slant, with a splash where each one lands.
  // Snow: flakes drifting down and swaying. Speeds are in canvas pixels per
  // second (one tile is about one metre): rain about 9 m/s, snow about 1 m/s.
  drawWeather(now: number, dt: number) {
    const { ctx } = this
    const W = this.canvas.width
    const H = this.canvas.height
    const theme = THEMES[this.theme]
    const snow = theme.weather === 'snow'
    const common = this.sprites.common
    const want = this.weather ? Math.round(W * H / (snow ? 260 : 180)) : 0
    while (this.drops.length < want) this.drops.push(newDrop(W, H, snow, true))
    if (!this.weather && !this.drops.length && !this.splashes.length) return
    if (this.weather) {
      ctx.fillStyle = `rgba(${theme.rainTint}, ${snow ? 0.08 : 0.16})`
      ctx.fillRect(0, 0, W, H)
    }
    const keep: Drop[] = []
    for (const d of this.drops) {
      d.y += d.vy * dt
      d.x += d.vx * dt + (snow ? Math.sin(now * d.f + d.p) * 6 * dt : 0)
      if (d.y >= d.land) {
        if (!snow) this.splashes.push({ x: d.x, y: d.land, t0: now })
        if (this.weather && keep.length < want) keep.push(newDrop(W, H, snow, false))
        continue
      }
      common.draw(ctx, d.sprite, d.x, d.y)
      keep.push(d)
    }
    this.drops = keep
    this.splashes = this.splashes.filter((s) => now - s.t0 < 0.21)
    for (const s of this.splashes) {
      const name = frameAt('splash', now - s.t0)
      const { w } = common.size(name)
      common.draw(ctx, name, s.x - w / 2, s.y - 2)
    }
  }
}

function newDrop(W: number, H: number, snow: boolean, anywhere: boolean): Drop {
  const y = anywhere ? Math.random() * H : -8 - Math.random() * 20
  const land = y + 20 + Math.random() * (H - y)    // a drop lands somewhere on the ground below
  return snow
    ? {
        x: Math.random() * W, y, land: H + 4, vy: 14 + Math.random() * 10, vx: 3,
        f: 1 + Math.random() * 2, p: Math.random() * 6,
        sprite: 'snow_flake_' + (Math.random() < 0.2 ? 0 : Math.random() < 0.5 ? 1 : 2),
      }
    : { x: Math.random() * (W + 20) - 10, y, land, vy: 150 + Math.random() * 30, vx: -18, f: 0, p: 0, sprite: 'rain_drop' }
}

// A filled circle made of whole pixels (no anti-aliased edge).
function pixelDisc(ctx: CanvasRenderingContext2D, cx: number, cy: number, r: number) {
  for (let dy = -r; dy <= r; dy++) {
    const half = Math.floor(Math.sqrt(r * r - dy * dy))
    ctx.fillRect(cx - half, cy + dy, half * 2 + 1, 1)
  }
}