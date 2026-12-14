import { describe, expect, it } from 'vitest'
import { scenery } from '@/lib/world'
import { GameState, describe as describeStep } from '@/lib/game'
import { isRainyDay } from '@/lib/themes'

const TILE = 16
const cellOf = (p: { x: number; base: number }) => ({ col: Math.floor(p.x / TILE), row: Math.floor(p.base / TILE) })

describe('scenery', () => {
  it('keeps every border prop off the playable cells', () => {
    for (const [rows, cols] of [[5, 5], [7, 7], [5, 9], [3, 2]]) {
      const { props } = scenery(rows, cols)
      for (const p of props.filter((q) => q.sprite.startsWith('border_'))) {
        const { row, col } = cellOf(p)
        const inside = row >= 1 && row <= rows && col >= 1 && col <= cols
        expect(inside, `${p.sprite} at ${row},${col} on a ${rows}x${cols} map`).toBe(false)
      }
    }
  })

  it('puts the house and the campfire in the back row, outside the map', () => {
    const { props, fire } = scenery(5, 5)
    const house = props.find((p) => p.sprite === 'house')
    expect(house).toBeDefined()
    expect(house!.base).toBeLessThan(TILE)
    expect(fire).not.toBeNull()
    expect(fire!.base).toBeLessThan(TILE)
  })

  it('is the same every time', () => {
    expect(scenery(5, 5)).toEqual(scenery(5, 5))
  })
})

describe('weather', () => {
  it('rains on about a third of the days in auto mode', () => {
    let n = 0
    for (let d = 1; d <= 1000; d++) n += isRainyDay(d) ? 1 : 0
    expect(n).toBeGreaterThan(250)
    expect(n).toBeLessThan(420)
  })
})

describe('GameState', () => {
  it('follows the protocol', () => {
    const s = new GameState()
    s.apply({ type: 'map', rows: ['..#..', '.F...'] })
    s.apply({ type: 'step', episode: 1, day: 1, tick: 1, hunger: 0, food: 3, row: 1, col: 1, map_food: true, action: 'MOVE_EAST', status: 'RUNNING', epsilon: 0.2, exploring: false, reward: 0 })
    s.apply({ type: 'step', episode: 1, day: 1, tick: 2, hunger: 0, food: 3, row: 1, col: 2, map_food: true, action: 'MOVE_EAST', status: 'RUNNING', epsilon: 0.2, exploring: false, reward: 0 })
    expect(describeStep(s.step, s.previous)).toBe('Walking east')
  })
})
