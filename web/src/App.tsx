import { useEffect } from 'react'
import { loadSprites } from '@/lib/atlas'
import { THEME_KEYS } from '@/lib/themes'

export default function App() {
  useEffect(() => {
    loadSprites(THEME_KEYS).then((s) => console.log(Object.keys(s.common.frames).length, 'sprites comuns'))
  }, [])
  return <h1>Survplay</h1>
}