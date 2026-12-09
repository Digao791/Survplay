// Entry point: loads the sprites, connects to the bridge and wires the page.

import { Atlas } from "./sprites.js";
import { GameState } from "./game.js";
import { Renderer } from "./renderer.js";
import { Hud } from "./hud.js";
import { connect, setSpeed, stepSeconds } from "./stream.js";

const $ = (id) => document.getElementById(id);
const seconds = () => performance.now() / 1000;

const atlas = await Atlas.load("assets/sprites.json");
atlas.paintIcons();

const state = new GameState();
const renderer = new Renderer($("world"), atlas);
const hud = new Hud(atlas);

// ---------------------------------------------------------------- banner
let bannerTimer = 0;
function banner(text, ms = 1600) {
  const el = $("banner");
  el.textContent = text;
  el.hidden = false;
  clearTimeout(bannerTimer);
  if (ms) bannerTimer = setTimeout(() => { el.hidden = true; }, ms);
}

// ---------------------------------------------------------------- connection
function showConnection(kind, text) {
  const el = $("conn");
  el.dataset.state = kind;
  el.textContent = text;
}

const source = connect(onMessage, (status) => {
  if (status === "open") showConnection("open", "Connected to the bridge");
  else if (state.exitCode === undefined) showConnection("lost", "Connection lost, retrying…");
});

function onMessage(msg) {
  const change = state.apply(msg);
  switch (change) {
    case "map":
      renderer.setMap(state.rows);
      fitCanvas();
      $("waiting").hidden = true;
      break;
    case "step": {
      const step = state.step;
      renderer.onStep(step, state.previous, stepSeconds(state.speed), seconds());
      if (state.speed !== "turbo") {
        if (step.status === "DEAD") banner(`Died on day ${step.day}`);
        if (step.status === "GOAL_REACHED") banner(`Survived ${step.day} days!`);
      }
      break;
    }
    case "control":
      document.querySelectorAll("[data-speed]").forEach((b) =>
        b.setAttribute("aria-pressed", String(b.dataset.speed === msg.speed)));
      break;
    case "done":
      banner(`Training finished: ${msg.episodes} episodes`, 0);
      break;
    case "exit":
      showConnection("exit", msg.code === 0 ? "Training program finished" : `Training program stopped (code ${msg.code})`);
      source.close();      // otherwise the browser reconnects and replays the end
      break;
  }
  if (change) hud.update(state);
}

// ---------------------------------------------------------------- drawing
function fitCanvas() {
  const box = $("screen").getBoundingClientRect();
  renderer.fit(box.width, box.height);
}
new ResizeObserver(fitCanvas).observe($("screen"));

function frame() {
  renderer.draw(seconds());
  requestAnimationFrame(frame);
}
requestAnimationFrame(frame);

// ---------------------------------------------------------------- controls
function request(speed) {
  setSpeed(speed).catch((error) => console.error(error));
}

document.querySelectorAll("[data-speed]").forEach((button) =>
  button.addEventListener("click", () => request(button.dataset.speed)));

// Space toggles pause (back to the last speed), 1 to 4 pick a speed.
let resumeSpeed = "normal";
document.addEventListener("keydown", (event) => {
  if (event.target.closest("input, textarea") || event.metaKey || event.ctrlKey || event.altKey) return;
  const keys = { "1": "slow", "2": "normal", "3": "fast", "4": "turbo" };
  if (event.key === " ") {
    event.preventDefault();
    if (state.speed === "pause") request(resumeSpeed);
    else { resumeSpeed = state.speed || "normal"; request("pause"); }
  } else if (keys[event.key]) {
    request(keys[event.key]);
  }
});
