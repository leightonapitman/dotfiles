// Menu bar countdown timer module for Hammerspoon 2.
// Triggered via URL event: hammerspoon2://timer?seconds=90&label=tea
// Also exposed as `globalThis.dotfilesTimer` for `hs2` CLI access.

let nextId = 1;
const timers = [];
let menuBarItem = null;
let tickTimer = null;

function pad2(n) {
  return n < 10 ? "0" + String(n) : String(n);
}

function formatClock(totalSeconds) {
  const secs = Math.max(0, Math.ceil(totalSeconds));
  const h = Math.floor(secs / 3600);
  const m = Math.floor((secs % 3600) / 60);
  const s = secs % 60;
  if (h > 0) {
    return h + ":" + pad2(m) + ":" + pad2(s);
  }
  return m + ":" + pad2(s);
}

function playDoneSound() {
  if (hs.sound && typeof hs.sound.named === "function") {
    try {
      const snd = hs.sound.named("Glass");
      if (snd && typeof snd.play === "function") {
        snd.play();
      }
    } catch (_) {
      // Ignore audio errors when unavailable.
    }
  }
}

function notifyDone(timer) {
  const title = timer.label ? "Timer Done: " + timer.label : "Timer Done";
  const body = formatClock(timer.totalSeconds) + " elapsed";

  if (hs.notify && typeof hs.notify.create === "function") {
    try {
      const n = hs.notify.create({
        title: title,
        body: body,
        sound: true,
      });
      n.send();
      playDoneSound();
      return;
    } catch (_) {
      // Fall back to hs.notify.show below.
    }
  }

  if (hs.notify && typeof hs.notify.show === "function") {
    hs.notify.show(title, body);
  }
  playDoneSound();
}

function buildMenu() {
  if (timers.length === 0) {
    return [{ title: "No active timers", disabled: true }];
  }

  const items = [];
  for (const t of timers) {
    const status = t.paused ? " (paused)" : "";
    const labelPart = t.label ? " · " + t.label : "";
    items.push({
      title: formatClock(t.remainingSeconds) + labelPart + status,
      menu: [
        {
          title: t.paused ? "Resume" : "Pause",
          fn: () => togglePause(t.id),
        },
        {
          title: "+1 min",
          fn: () => addSeconds(t.id, 60),
        },
        {
          title: "+5 min",
          fn: () => addSeconds(t.id, 300),
        },
        { title: "-" },
        {
          title: "Cancel",
          fn: () => cancel(t.id),
        },
      ],
    });
  }

  if (timers.length > 1) {
    items.push({ title: "-" });
    items.push({
      title: "Cancel All Timers",
      fn: () => clearAll(),
    });
  }

  return items;
}

function ensureMenuBar() {
  if (!menuBarItem && hs.menubar && typeof hs.menubar.create === "function") {
    menuBarItem = hs.menubar.create();
    if (menuBarItem) {
      menuBarItem.tooltip = "Active Timers";
      menuBarItem.setMenu(() => buildMenu());
    }
  }
  return menuBarItem;
}

function destroyMenuBar() {
  if (menuBarItem) {
    if (typeof menuBarItem.destroy === "function") {
      menuBarItem.destroy();
    } else if (typeof menuBarItem.hide === "function") {
      menuBarItem.hide();
    }
    menuBarItem = null;
  }
}

function updateMenuBar() {
  if (timers.length === 0) {
    destroyMenuBar();
    stopTicking();
    return;
  }

  const item = ensureMenuBar();
  if (!item) {
    return;
  }

  // Show the soonest-finishing timer in the menu bar title.
  const sorted = timers.slice().sort((a, b) => a.remainingSeconds - b.remainingSeconds);
  const primary = sorted[0];
  let title = "⏱ " + formatClock(primary.remainingSeconds);
  if (primary.paused) {
    title += " ⏸";
  }
  if (primary.label) {
    const shortLabel = primary.label.length > 16 ? primary.label.slice(0, 15) + "…" : primary.label;
    title += " · " + shortLabel;
  }
  if (timers.length > 1) {
    title += " (+" + (timers.length - 1) + ")";
  }
  item.title = title;
}

function stopTicking() {
  if (tickTimer) {
    if (typeof tickTimer.stop === "function") {
      tickTimer.stop();
    }
    tickTimer = null;
  }
}

function startTicking() {
  if (tickTimer) {
    return;
  }
  tickTimer = hs.timer.doEvery(1, () => {
    const now = Date.now();
    for (let i = timers.length - 1; i >= 0; i--) {
      const t = timers[i];
      if (t.paused) {
        continue;
      }
      t.remainingSeconds = Math.max(0, (t.endsAt - now) / 1000);
      if (t.remainingSeconds <= 0) {
        timers.splice(i, 1);
        notifyDone(t);
      }
    }
    updateMenuBar();
  });
}

function start(seconds, label) {
  const secs = Number(seconds);
  if (!Number.isFinite(secs) || secs < 1) {
    return null;
  }
  const cleanLabel = typeof label === "string" ? label.trim() : "";
  const timer = {
    id: nextId++,
    label: cleanLabel,
    totalSeconds: Math.round(secs),
    remainingSeconds: Math.round(secs),
    paused: false,
    endsAt: Date.now() + Math.round(secs) * 1000,
  };
  timers.push(timer);
  startTicking();
  updateMenuBar();
  return timer.id;
}

function cancel(id) {
  const idx = timers.findIndex((t) => t.id === id);
  if (idx >= 0) {
    timers.splice(idx, 1);
    updateMenuBar();
    return true;
  }
  return false;
}

function togglePause(id) {
  const t = timers.find((item) => item.id === id);
  if (!t) {
    return false;
  }
  if (t.paused) {
    t.paused = false;
    t.endsAt = Date.now() + t.remainingSeconds * 1000;
  } else {
    t.remainingSeconds = Math.max(0, (t.endsAt - Date.now()) / 1000);
    t.paused = true;
  }
  updateMenuBar();
  return true;
}

function addSeconds(id, delta) {
  const t = timers.find((item) => item.id === id);
  if (!t) {
    return false;
  }
  t.totalSeconds += delta;
  t.remainingSeconds += delta;
  if (!t.paused) {
    t.endsAt += delta * 1000;
  }
  updateMenuBar();
  return true;
}

function clearAll() {
  timers.length = 0;
  updateMenuBar();
}

function list() {
  return timers.map((t) => ({
    id: t.id,
    label: t.label,
    remainingSeconds: Math.ceil(t.remainingSeconds),
    paused: t.paused,
  }));
}

function setup() {
  if (hs.urlevent && typeof hs.urlevent.bind === "function") {
    hs.urlevent.bind("timer", (_eventName, params) => {
      const p = params || {};
      if (p.action === "clear") {
        clearAll();
        return;
      }
      if (p.action === "cancel" && p.id) {
        cancel(Number(p.id));
        return;
      }
      if (p.seconds) {
        start(Number(p.seconds), p.label || "");
      }
    });
  }
}

module.exports = { setup, start, cancel, togglePause, addSeconds, clearAll, list };
