import { THEMES, THEME_KEYS } from '@/lib/themes'
import type { ThemeKey, WeatherMode } from '@/lib/themes'

const WEATHER: Record<WeatherMode, string> = { auto: 'Auto', on: 'On', off: 'Off' }

interface Props {
  theme: ThemeKey
  onTheme: (theme: ThemeKey) => void
  weather: WeatherMode
  onWeather: (mode: WeatherMode) => void
  snow: boolean
}

// Picks the map theme and the weather. 'Auto' rains on about one in-game
// day in three; on the snow map it snows instead.
export default function ThemePicker({ theme, onTheme, weather, onWeather, snow }: Props) {
  return (
    <div className="pickers">
      <div className="seg" role="radiogroup" aria-label="Map theme">
        {THEME_KEYS.map((key) => (
          <button key={key} role="radio" aria-label={THEMES[key].label} aria-checked={theme === key} data-swatch={key} onClick={() => onTheme(key)}>
            <span className="txt">{THEMES[key].label}</span>
          </button>
        ))}
      </div>
      <div className="seg" role="radiogroup" aria-label={snow ? 'Snowfall' : 'Rain'}>
        <span className="seg-label">{snow ? 'Snow' : 'Rain'}</span>
        {(Object.keys(WEATHER) as WeatherMode[]).map((key) => (
          <button key={key} role="radio" aria-checked={weather === key} onClick={() => onWeather(key)}>{WEATHER[key]}</button>
        ))}
      </div>
    </div>
  )
}
