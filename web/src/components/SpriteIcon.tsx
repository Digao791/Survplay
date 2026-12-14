import { useEffect, useRef } from 'react'
import type { Sprites } from '@/lib/atlas'

interface Props {
  sprites: Sprites | null
  name: string
  colour?: string | null     // paints every pixel in this colour (for the white icons)
  className?: string
  title?: string
}

// One sprite from the common sheet on a small canvas, scaled up by CSS.
export default function SpriteIcon({ sprites, name, colour = null, className = 'icon', title }: Props) {
  const ref = useRef<HTMLCanvasElement>(null)
  useEffect(() => {
    const canvas = ref.current
    if (!canvas || !sprites) return
    const src = sprites.common.canvas(name, colour)
    canvas.width = src.width
    canvas.height = src.height
    const ctx = canvas.getContext('2d')!
    ctx.clearRect(0, 0, canvas.width, canvas.height)
    ctx.drawImage(src, 0, 0)
  }, [sprites, name, colour])
  return <canvas ref={ref} className={className} title={title} aria-hidden={title ? undefined : true} />
}