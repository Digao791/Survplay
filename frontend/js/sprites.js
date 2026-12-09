// Loads the sprite sheet built by tools/build_sprites.py and draws sprites by name.

// Frame lists and how long each frame stays, in seconds. Frame names come
// from art/sprites.txt. "walk" animations are stretched over one move instead.
export const ANIMATIONS = {
  idle_south: { frames: ["hero_south_0", "hero_south_1"], durations: [2.4, 0.15] },   // blink
  idle_north: { frames: ["hero_north_0"], durations: [1] },
  idle_east:  { frames: ["hero_east_0"], durations: [1] },
  walk_south: { frames: ["hero_south_walk_0", "hero_south_0", "hero_south_walk_1", "hero_south_0"] },
  walk_north: { frames: ["hero_north_walk_0", "hero_north_0", "hero_north_walk_1", "hero_north_0"] },
  walk_east:  { frames: ["hero_east_walk_0", "hero_east_walk_1"] },
  eat:        { frames: ["hero_eat_0", "hero_eat_1"], durations: [0.18, 0.18] },
  cheer:      { frames: ["hero_cheer_0", "hero_cheer_1"], durations: [0.25, 0.25] },
  sparkle:    { frames: ["fx_sparkle_0", "fx_sparkle_1"], durations: [0.12, 0.12] },
};

export class Atlas {
  static async load(url) {
    const meta = await (await fetch(url)).json();
    const image = new Image();
    image.src = new URL(meta.image, new URL(url, location.href)).href;
    await image.decode();
    return new Atlas(image, meta);
  }

  constructor(image, meta) {
    this.image = image;
    this.size = meta.size;
    this.frames = meta.frames;
  }

  // Draws sprite `name` with its top-left corner at (x, y). flip mirrors it horizontally.
  draw(ctx, name, x, y, flip = false) {
    const box = this.frames[name];
    if (!box) throw new Error("unknown sprite: " + name);
    const [sx, sy, w, h] = box;
    x = Math.round(x); y = Math.round(y);
    if (!flip) {
      ctx.drawImage(this.image, sx, sy, w, h, x, y, w, h);
      return;
    }
    ctx.save();
    ctx.translate(x + w, y);
    ctx.scale(-1, 1);
    ctx.drawImage(this.image, sx, sy, w, h, 0, 0, w, h);
    ctx.restore();
  }

  // Frame of a timed animation at time t (seconds), looping.
  frameAt(animation, t) {
    const { frames, durations } = ANIMATIONS[animation];
    const total = durations.reduce((a, b) => a + b, 0);
    let rest = t % total;
    for (let i = 0; i < frames.length; i++) {
      if (rest < durations[i]) return frames[i];
      rest -= durations[i];
    }
    return frames[frames.length - 1];
  }

  // Frame of a walk animation at progress k (0..1) through one move.
  frameAtProgress(animation, k) {
    const { frames } = ANIMATIONS[animation];
    return frames[Math.min(frames.length - 1, Math.floor(k * frames.length))];
  }

  // Paints every <canvas class="icon" data-sprite="name"> under root.
  paintIcons(root = document) {
    root.querySelectorAll("canvas[data-sprite]").forEach((canvas) => this.paintIcon(canvas, canvas.dataset.sprite));
  }

  paintIcon(canvas, name) {
    canvas.width = this.size;
    canvas.height = this.size;
    const ctx = canvas.getContext("2d");
    ctx.clearRect(0, 0, this.size, this.size);
    this.draw(ctx, name, 0, 0);
    canvas.dataset.sprite = name;
  }
}
