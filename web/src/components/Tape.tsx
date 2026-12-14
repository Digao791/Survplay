import type { Sprites } from '@/lib/atlas'
import type { Action } from '@/types/protocol'
import type { TapeItem } from '@/hooks/useBridge'
import SpriteIcon from '@/components/SpriteIcon'

const ICONS: Record<Action, string> = {
  MOVE_NORTH: 'act_north', MOVE_SOUTH: 'act_south', MOVE_EAST: 'act_east',
  MOVE_WEST: 'act_west', WAIT: 'act_wait', EAT: 'act_eat',
}
const SLOTS = 16
const COLOURS = { table: '#9fd35c', random: '#f2a23c' }   // same as --table and --random in styles.css

// The latest decisions, newest on the right: green when the action came from
// the Q-table, orange when it was random (exploration).
export default function Tape({ items, sprites }: { items: TapeItem[]; sprites: Sprites | null }) {
  return (
    <div className="panel tape">
      <div className="row">
        <span className="lbl">Last decisions</span>
        <span className="legend"><i className="key q" />Q-table <i className="key r" />random</span>
      </div>
      <ol className="slots" aria-label="The latest actions, newest on the right">
        {Array.from({ length: SLOTS - items.length }, (_, i) => <li key={'e' + i} className="empty" />)}
        {items.map((item, i) => (
          <li key={i} style={{ opacity: 0.35 + 0.65 * ((i + 1) / items.length) }}>
            <SpriteIcon sprites={sprites} name={ICONS[item.action]}
                        colour={item.random ? COLOURS.random : COLOURS.table} title={item.action} />
          </li>
        ))}
      </ol>
    </div>
  )
}
