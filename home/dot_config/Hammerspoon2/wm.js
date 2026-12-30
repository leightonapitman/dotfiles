// Window management (`wm` capability) in JavaScript for macOS via Hammerspoon 2.
// Uses Ctrl + Alt + Cmd as the window-management chord.

const MOD = ["ctrl", "alt", "cmd"];
const bindings = [];

function moveFocused(unit) {
  const win = hs.window.focusedWindow();
  if (!win) {
    return;
  }
  const screen = win.screen;
  if (!screen) {
    return;
  }
  const f = screen.frame;
  const rect = new HSRect(
    Math.round(f.x + f.w * unit.x),
    Math.round(f.y + f.h * unit.y),
    Math.round(f.w * unit.w),
    Math.round(f.h * unit.h)
  );
  win.moveAndResize(rect);
}

function moveToNextScreen() {
  const win = hs.window.focusedWindow();
  if (!win) {
    return;
  }
  const current = win.screen;
  if (!current) {
    return;
  }
  const screens = hs.screen && typeof hs.screen.all === "function"
    ? hs.screen.all()
    : [];
  if (!screens || screens.length < 2) {
    return;
  }
  let idx = screens.findIndex((s) => s === current || (s.id && current.id && s.id === current.id));
  if (idx < 0) {
    idx = 0;
  }
  const nextScreen = screens[(idx + 1) % screens.length];
  const curFrame = current.frame;
  const nextFrame = nextScreen.frame;
  const wf = win.frame;

  const relX = curFrame.w > 0 ? (wf.x - curFrame.x) / curFrame.w : 0;
  const relY = curFrame.h > 0 ? (wf.y - curFrame.y) / curFrame.h : 0;
  const relW = curFrame.w > 0 ? wf.w / curFrame.w : 1;
  const relH = curFrame.h > 0 ? wf.h / curFrame.h : 1;

  const rect = new HSRect(
    Math.round(nextFrame.x + nextFrame.w * relX),
    Math.round(nextFrame.y + nextFrame.h * relY),
    Math.round(nextFrame.w * relW),
    Math.round(nextFrame.h * relH)
  );
  win.moveAndResize(rect);
}

function setup() {
  // Halves (Vim-style h/j/k/l)
  bindings.push(hs.hotkey.bind(MOD, "h", () => moveFocused({ x: 0, y: 0, w: 0.5, h: 1 })));
  bindings.push(hs.hotkey.bind(MOD, "l", () => moveFocused({ x: 0.5, y: 0, w: 0.5, h: 1 })));
  bindings.push(hs.hotkey.bind(MOD, "k", () => moveFocused({ x: 0, y: 0, w: 1, h: 0.5 })));
  bindings.push(hs.hotkey.bind(MOD, "j", () => moveFocused({ x: 0, y: 0.5, w: 1, h: 0.5 })));

  // Maximize & centered focus layout
  bindings.push(hs.hotkey.bind(MOD, "m", () => moveFocused({ x: 0, y: 0, w: 1, h: 1 })));
  bindings.push(hs.hotkey.bind(MOD, "c", () => moveFocused({ x: 0.125, y: 0.08, w: 0.75, h: 0.84 })));

  // Multi-monitor movement
  bindings.push(hs.hotkey.bind(MOD, "n", moveToNextScreen));
}

module.exports = { setup, bindings };
