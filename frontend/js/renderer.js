// Draws the map, the hero and the effects on a canvas at native resolution
// (one tile = 16 canvas pixels). CSS scales the canvas up without smoothing.

import { facingOf } from "./game.js";

const NIGHT = "8, 14, 40";      // colour of the night overlay (r, g, b)

export class Renderer {
  constructor(canvas, atlas) {
    this.canvas = canvas;
    this.ctx = canvas.getContext("2d");
    this.atlas = atlas;
    this.tile = atlas.size;
    this.rows = null;
    this.hero = null;          // see onStep
    this.effects = [];         // {sprite or animation, row, col, until}
    this.graves = [];          // {row, col, until}
  }

  setMap(rows) {
    this.rows = rows;
    const cols = Math.max(...rows.map((r) => r.length));
    this.canvas.width = cols * this.tile;
    this.canvas.height = rows.length * this.tile;
    this.hero = null;
    this.effects = [];
    this.graves = [];
  }

  // Scales the canvas by the largest whole number that fits in the box (CSS pixels).
  fit(width, height) {
    if (!this.rows) return;
    const dpr = window.devicePixelRatio || 1;
    const scale = Math.max(1, Math.floor(Math.min(width * dpr / this.canvas.width, height * dpr / this.canvas.height)));
    this.canvas.style.width = (this.canvas.width * scale / dpr) + "px";
    this.canvas.style.height = (this.canvas.height * scale / dpr) + "px";
  }

  // Called for every step message. `seconds` is how long until the next step
  // (0 in turbo), so the walk takes exactly one step.
  onStep(step, previous, seconds, now) {
    const from = previous ? { row: previous.row, col: previous.col } : { row: step.row, col: step.col };
    const facing = facingOf(step.action) || (this.hero && this.hero.facing) || "south";
    const moved = from.row !== step.row || from.col !== step.col;
    this.hero = {
      from, to: { row: step.row, col: step.col }, facing,
      start: now, duration: moved ? Math.min(seconds, 0.35) : 0,
      action: step.action, status: step.status, hunger: step.hunger,
      exploring: step.exploring, tick: step.tick, mapFood: step.map_food,
      stepSeconds: seconds,
    };
    if (previous && previous.map_food && !step.map_food) {
      this.effects.push({ animation: "sparkle", row: step.row, col: step.col, until: now + 0.8 });
    }
    if (step.status === "DEAD") {                  // stays a moment after the respawn
      this.graves.push({ row: step.row, col: step.col, until: now + 1.6 });
    }
  }

  draw(now) {
    if (!this.rows) return;
    const { ctx, tile, atlas } = this;
    ctx.clearRect(0, 0, this.canvas.width, this.canvas.height);

    // Ground: a fixed pattern of three grass tiles.
    this.rows.forEach((line, r) => {
      for (let c = 0; c < line.length; c++) {
        const variant = [0, 0, 1, 0, 2, 0, 1][(r * 5 + c * 3) % 7];
        atlas.draw(ctx, "grass_" + variant, c * tile, r * tile);
      }
    });

    // Objects. The bush loses its fruit once map_food is false.
    const mapFood = this.hero ? this.hero.mapFood : true;
    this.rows.forEach((line, r) => {
      for (let c = 0; c < line.length; c++) {
        if (line[c] === "#") atlas.draw(ctx, "rock", c * tile, r * tile);
        if (line[c] === "F") atlas.draw(ctx, mapFood ? "bush_fruit" : "bush", c * tile, r * tile);
      }
    });

    this.graves = this.graves.filter((g) => g.until > now);
    this.graves.forEach((g) => atlas.draw(ctx, "grave", (g.col - 1) * tile, (g.row - 1) * tile));

    if (this.hero) this.drawHero(now);

    this.effects = this.effects.filter((e) => e.until > now);
    this.effects.forEach((e) =>
      atlas.draw(ctx, atlas.frameAt(e.animation, now), (e.col - 1) * tile, (e.row - 1) * tile));

    this.drawNight();
  }

  drawHero(now) {
    const { ctx, tile, atlas, hero } = this;
    const k = hero.duration > 0 ? Math.min(1, (now - hero.start) / hero.duration) : 1;
    const row = hero.from.row + (hero.to.row - hero.from.row) * k;
    const col = hero.from.col + (hero.to.col - hero.from.col) * k;
    const x = (col - 1) * tile;                    // row/col are 1-based
    const y = (row - 1) * tile;
    if (hero.status === "DEAD") {                  // a grave until the next episode starts
      atlas.draw(ctx, "grave", x, y);
      return;
    }

    const side = hero.facing === "east" || hero.facing === "west" ? "east" : hero.facing;
    const flip = hero.facing === "west";
    let sprite;
    if (hero.status === "GOAL_REACHED") sprite = atlas.frameAt("cheer", now);
    else if (k < 1) sprite = atlas.frameAtProgress("walk_" + side, k);
    else if (hero.action === "EAT") sprite = atlas.frameAt("eat", now - hero.start);
    else sprite = atlas.frameAt("idle_" + side, now);
    atlas.draw(ctx, sprite, x, y, flip);

    // Bubbles above the head.
    if (hero.hunger >= 70) {
      const bob = Math.round(Math.sin(now * 6));
      atlas.draw(ctx, "fx_alert", x, Math.max(y - 10, -1) + bob);   // over the head; on row 1 it covers the face
    }
    if (hero.exploring && hero.stepSeconds >= 1 / 20) atlas.draw(ctx, "fx_dice", x, y);
  }

  // Darkens the map at night: tick 12 is noon, tick 0 midnight.
  drawNight() {
    if (!this.hero) return;
    const hour = this.hero.tick;
    const light = (1 - Math.cos(2 * Math.PI * hour / 24)) / 2;
    const dark = 0.55 * (1 - light) ** 1.4;
    this.ctx.fillStyle = `rgba(${NIGHT}, ${dark.toFixed(3)})`;
    this.ctx.fillRect(0, 0, this.canvas.width, this.canvas.height);
  }
}
