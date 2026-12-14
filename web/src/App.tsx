import { useBridge } from '@/hooks/useBridge'

export default function App() {
  const { state, conn, tape } = useBridge(() => {})
  return (
    <div>
      <h1>Survplay</h1>
      <p>{conn.text}</p>
      <p>Mapa: {state.rows ? state.rows.join(' / ') : 'esperando…'}</p>
      <p>Dia {state.step?.day ?? '-'}, fome {state.step?.hunger ?? '-'}, ação {state.step?.action ?? '-'}</p>
      <p>Últimas decisões: {tape.map((t) => t.action).join(', ')}</p>
    </div>
  )
}