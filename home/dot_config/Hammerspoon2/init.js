// Hammerspoon 2 entry point (macOS `wm`, hotkey, and timer automation adapter).
// Deployed to ~/.config/Hammerspoon2/init.js by chezmoi.
// Untracked machine/company overrides belong in ~/.config/Hammerspoon2/local.js.

console.log("Loading Hammerspoon 2 config...");

if (hs.permissions && typeof hs.permissions.requestNotifications === "function") {
  hs.permissions.requestNotifications();
}

if (hs.ipc && typeof hs.ipc.start === "function") {
  try {
    hs.ipc.start();
  } catch (err) {
    console.log("hs.ipc.start() skipped: " + String(err));
  }
}

const wm = require("./wm");
const hotkeys = require("./hotkeys");
const timer = require("./timer");

wm.setup();
hotkeys.setup();
timer.setup();

// Expose timer controls globally for `hs2` IPC access.
globalThis.dotfilesTimer = timer;

// Optional machine-local overrides (untracked by dotfiles).
try {
  require("./local");
} catch (_) {
  // No local.js override present.
}

if (hs.notify && typeof hs.notify.show === "function") {
  hs.notify.show("Hammerspoon 2", "Configuration loaded");
}
