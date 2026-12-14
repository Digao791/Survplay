// Draws the map as a clearing in its landscape: ground everywhere, a ring of
// trees (cacti, pines) around the playable cells, a house and a campfire in
// the back, then rocks, food, hero, effects, night and weather.
//
// The canvas is drawn at native resolution (one tile = 16 pixels) and scaled
// by a whole number in CSS, so pixels stay square and sharp.

import { TILE, frameAt, frameAtProgress } from '@/lib/atlas'
import type { Atlas, Sprites } from '@/lib/atlas'
import { facingOf } from '@/lib/game'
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
  mapFood: boolean; stepSeconds: number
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
      exploring: step.exploring, tick: step.tick, mapFood: step.map_food,
      stepSeconds: seconds,
    }
    if (previous && previous.map_food && !step.map_food) {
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
    const mapFood = this.hero ? this.hero.mapFood : true
    this.rows.forEach((line, r) => {
      for (let c = 0; c < line.length; c++) {
        const [x, y] = this.at(r + 1, c + 1)
        if (line[c] === '#') items.push({ atlas: art, sprite: 'rock', x: x + 8, base: y + 15 })
        if (line[c] === 'F') items.push({ atlas: art, sprite: mapFood ? 'bush_fruit' : 'bush', x: x + 8, base: y + 15 })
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
}