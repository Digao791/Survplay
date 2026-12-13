import type { Speed } from '@/types/protocol'

export const SPEEDS: Record<Speed, number> = { pause: 0, slow: 4, normal: 16, fast: 64, turbo: 0 }   // steps/s; turbo is unpaced

// Seconds between two steps at a speed (0 for pause and turbo: no walk animation).
export function stepSeconds(speed: Speed | null): number {
  const rate = speed ? SPEEDS[speed] : 0
  return rate ? 1 / rate : 0
}