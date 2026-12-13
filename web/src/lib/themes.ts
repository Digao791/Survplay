// Os três temas. O mapa do jogo é o mesmo em todos (o layout do Ada:
// "." chão, "#" pedra, "F" comida); só mudam a arte e o clima.

export type ThemeKey = "forest" | "desert" | "snow";
export type WeatherMode = "auto" | "on" | "off";

export interface Theme {
  label: string;
  weather: "rain" | "snow";   // chuva com respingos ou neve caindo
  night: string;              // cor da camada de noite, "r, g, b"
  rainTint: string;           // cor sobre o mapa enquanto chove, "r, g, b"
}

export const THEMES: Record<ThemeKey, Theme> = {
  forest: { label: "Forest", weather: "rain", night: "18, 14, 40", rainTint: "40, 52, 70" },
  desert: { label: "Desert", weather: "rain", night: "30, 16, 40", rainTint: "70, 60, 70" },
  snow:   { label: "Snow",   weather: "snow", night: "14, 18, 48", rainTint: "120, 140, 170" },
};

export const THEME_KEYS = Object.keys(THEMES) as ThemeKey[];
export const WEATHER_MODES: WeatherMode[] = ["auto", "on", "off"];

// Hash determinístico em [0, 1): mesmo número de entrada, mesmo resultado.
export function hash(a: number, b = 0, seed = 0): number {
  let h = (a * 374761393 + b * 668265263 + seed * 2147483647) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  h ^= h >>> 16;
  return (h >>> 0) / 4294967296;
}

// No modo auto, cerca de 1 dia em 3 tem chuva (os mesmos dias em toda execução).
export function isRainyDay(day: number): boolean {
  return hash(day, 7, 3) < 0.33;
}