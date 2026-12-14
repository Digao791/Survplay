import { GOAL_DAYS, describe } from '@/lib/game'
import type { GameState } from '@/lib/game'
import type { Sprites } from '@/lib/atlas'
import SpriteIcon from '@/components/SpriteIcon'
import Chart from '@/components/Chart'

interface Props { state: GameState; sprites: Sprites | null; raining: boolean; snow: boolean }

const MAX_FOOD_PIPS = 30

// The panel next to the map: day, hunger, rations, what the player is doing,
// statistics and the chart of days per episode.
export default function Hud({ state, sprites, raining, snow }: Props) {
  const step = state.step
  const s = state.stats()
  const hunger = step ? Math.min(100, step.hunger) : 0
  const food = step ? step.food : 0
  const daytime = step && step.tick >= 6 && step.tick < 19

  return (
    <>
      <div className="panel clock">
        <SpriteIcon sprites={sprites} name={daytime || !step ? 'icon_sun' : 'icon_moon'} className="icon big-icon" />
        <div>
          <div className="big">
            {step ? `Day ${step.day}` : 'Day -'}{' '}
            <span className="dim">{step ? String(step.tick).padStart(2, '0') + ':00' : '--:--'}</span>
          </div>
          <div className="lbl">
            Episode <b>{step ? step.episode : '-'}</b> · goal {GOAL_DAYS} days{raining ? (snow ? ' · snowing' : ' · raining') : ''}
          </div>
        </div>
      </div>

      <div className="panel needs">
        <div className="row">
          <span className="lbl"><SpriteIcon sprites={sprites} name="icon_hunger" />Hunger</span>
          <b>{step ? step.hunger : 0} / 100</b>
        </div>
        <div className="bar" role="meter" aria-valuemin={0} aria-valuemax={100} aria-valuenow={hunger} aria-label="Hunger">
          <i style={{ width: hunger + '%' }} className={hunger >= 70 ? 'danger' : hunger >= 40 ? 'warn' : ''} />
        </div>
        <div className="row gap">
          <span className="lbl"><SpriteIcon sprites={sprites} name="icon_food" />Rations</span>
          <b>{food}</b>
        </div>
        <div className="pips" aria-hidden="true">
          {Array.from({ length: Math.max(MAX_FOOD_PIPS, food) }, (_, i) => <b key={i} className={i < food ? 'on' : ''} />)}
        </div>
      </div>

      <div className="panel now">
        <div className="lbl">The player is</div>
        <div className="doing">{describe(step, state.previous)}</div>
        <div className={'why' + (step && step.exploring ? ' random' : '')}>
          <SpriteIcon sprites={sprites} name={step && step.exploring ? 'icon_dice' : 'icon_table'} />
          {!step ? '-' : step.exploring ? 'Random move (exploration)' : 'Best move from the Q-table'}
        </div>
      </div>

      <dl className="panel">
        <div className="panel"><dt>Best day</dt><dd>{s.best}</dd></div>
        <div className="panel"><dt>Avg, last 10</dt><dd>{s.average}</dd></div>
        <div className="panel"><dt>Wins</dt><dd>{s.wins}</dd></div>
        <div className="panel"><dt>Deaths</dt><dd>{s.deaths}</dd></div>
        <div className="panel"><dt>Exploration ε</dt><dd>{step ? Number(step.epsilon).toFixed(3) : '-'}</dd></div>
        <div className="panel"><dt>Last reward</dt><dd>{s.lastReward ?? '-'}</dd></div>
      </dl>

      <div className="panel chart">
        <div className="row"><span className="lbl">Days survived per episode</span><span className="lbl">record {s.best}</span></div>
        <Chart episodes={state.episodes} />
      </div>
    </>
  )
}
