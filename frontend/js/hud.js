// The panel next to the map: day, hunger, food, what the player is doing,
// statistics and the chart of days per episode.

import { GOAL_DAYS, describe } from "./game.js";

const $ = (id) => document.getElementById(id);
const MAX_FOOD_PIPS = 33;

export class Hud {
  constructor(atlas) {
    this.atlas = atlas;
    this.pips = $("pips");
    this.chart = $("chart");
    this.chartEpisodes = -1;
    this.state = null;
    new ResizeObserver(() => {
      this.chartEpisodes = -1;
      if (this.state) this.update(this.state);
    }).observe(this.chart);
  }

  update(state) {
    this.state = state;
    const step = state.step;
    if (step) {
      $("day").textContent = "Day " + step.day;
      $("clock").textContent = String(step.tick).padStart(2, "0") + ":00";
      this.setIcon($("dayIcon"), step.tick >= 6 && step.tick < 19 ? "icon_sun" : "icon_moon");
      $("episode").textContent = step.episode;

      const hunger = Math.min(100, step.hunger);
      $("hungerText").textContent = step.hunger + " / 100";
      const bar = $("hungerBar");
      bar.style.width = hunger + "%";
      bar.style.background = hunger >= 70 ? "var(--red)" : hunger >= 40 ? "var(--amber)" : "var(--leaf)";

      $("foodText").textContent = step.food;
      this.drawPips(step.food);

      $("doing").textContent = describe(step, state.previous);
      $("why").textContent = step.exploring ? "Random move (exploration)" : "Best move from the Q-table";
      this.setIcon($("whyIcon"), step.exploring ? "icon_dice" : "icon_table");
      $("epsilon").textContent = Number(step.epsilon).toFixed(3);
    }

    const s = state.stats();
    $("best").textContent = s.best;
    $("avg").textContent = s.average;
    $("wins").textContent = s.wins;
    $("deaths").textContent = s.deaths;
    $("reward").textContent = s.lastReward ?? "-";
    $("chartNote").textContent = "record " + s.best;
    if (this.chartEpisodes !== state.episodes.length) this.drawChart(state.episodes);
  }

  setIcon(canvas, name) {
    if (canvas.dataset.sprite !== name) this.atlas.paintIcon(canvas, name);
  }

  drawPips(food) {
    const count = Math.max(MAX_FOOD_PIPS, food);
    while (this.pips.children.length < count) this.pips.appendChild(document.createElement("b"));
    [...this.pips.children].forEach((pip, i) => pip.classList.toggle("on", i < food));
  }

  // Bars for the latest episodes, green when the player reached the goal.
  drawChart(episodes) {
    this.chartEpisodes = episodes.length;
    const W = this.chart.clientWidth, H = this.chart.clientHeight;
    if (!W) return;
    const n = Math.max(10, Math.min(60, Math.floor(W / 7)));
    const data = episodes.slice(-n);
    const plotW = W - 30, bw = plotW / n;
    const top = Math.max(GOAL_DAYS, ...data.map((e) => e.end_day));
    const y = (v) => H - 16 - (H - 26) * v / top;

    let svg = `<line x1="0" x2="${plotW}" y1="${y(GOAL_DAYS)}" y2="${y(GOAL_DAYS)}" stroke="#3a6b4b" stroke-dasharray="4 4"/>` +
              `<text x="${W - 26}" y="${y(GOAL_DAYS) + 4}" fill="#a3b8a8" font-size="13">${GOAL_DAYS}</text>`;
    svg += data.map((e, i) => {
      const top = y(e.end_day);
      const fill = e.outcome === "GOAL_REACHED" ? "#7cc35a" : "#4a6b56";
      return `<rect x="${(i * bw + 1).toFixed(1)}" y="${top.toFixed(1)}" width="${Math.max(1, bw - 2).toFixed(1)}" ` +
             `height="${(H - 16 - top).toFixed(1)}" rx="1.5" fill="${fill}"><title>Episode ${e.episode}: day ${e.end_day}</title></rect>`;
    }).join("");
    if (data.length) {
      svg += `<text x="0" y="${H - 1}" fill="#a3b8a8" font-size="13">ep. ${data[0].episode}</text>` +
             `<text x="${plotW}" y="${H - 1}" fill="#a3b8a8" font-size="13" text-anchor="end">ep. ${data[data.length - 1].episode}</text>`;
    } else {
      svg += `<text x="0" y="${H / 2}" fill="#a3b8a8" font-size="13">no finished episode yet</text>`;
    }
    this.chart.innerHTML = svg;
  }
}
