// Global app focus-or-launch hotkeys & quick workflows via Hammerspoon 2.

const MOD = ["ctrl", "alt", "cmd"];
const bindings = [];

function runAsync(path, args) {
  if (!hs.task || typeof hs.task.runAsync !== "function") {
    return Promise.reject(new Error("hs.task.runAsync unavailable"));
  }
  return Promise.resolve(hs.task.runAsync(path, args));
}

function focusOrLaunch(appName) {
  return () => {
    runAsync("/usr/bin/open", ["-a", appName]).catch((err) => {
      console.log("Failed to launch " + appName + ": " + String(err));
    });
  };
}

function quickNotePrompt() {
  const script = [
    'text returned of (display dialog "Append to today\'s daily note:"',
    'with title "Quick Note" default answer "" buttons {"Cancel", "Save"} default button "Save")',
  ].join(" ");

  runAsync("/usr/bin/osascript", ["-e", script])
    .then((res) => {
      const code = res && typeof res.exitCode === "number" ? res.exitCode : (res && typeof res.status === "number" ? res.status : 0);
      if (code !== 0) {
        return;
      }
      const rawOut = (res && (res.stdout ?? res.stdOut ?? res.output)) || "";
      const text = String(rawOut).trim();
      if (!text) {
        return;
      }
      return runAsync("/bin/sh", ["-c", '"$HOME/.local/bin/note" "$1"', "--", text]).then((saveRes) => {
        const saveCode = saveRes && typeof saveRes.exitCode === "number" ? saveRes.exitCode : (saveRes && typeof saveRes.status === "number" ? saveRes.status : 0);
        if (hs.notify && typeof hs.notify.show === "function") {
          hs.notify.show("Quick Note", saveCode === 0 ? "Note saved" : "Failed to save note (exit " + saveCode + ")");
        }
      });
    })
    .catch((err) => {
      console.log("Quick Note cancelled or failed: " + String(err));
    });
}

function setup() {
  // Reload Hammerspoon 2 config
  bindings.push(hs.hotkey.bind(MOD, "r", () => hs.reload()));

  // Quick app focus/launch
  bindings.push(hs.hotkey.bind(MOD, "t", focusOrLaunch("Rex")));
  bindings.push(hs.hotkey.bind(MOD, "o", focusOrLaunch("Obsidian")));

  // Quick-capture note dialog (calls portable ~/.local/bin/note; works even without Alfred)
  bindings.push(hs.hotkey.bind(MOD, "space", quickNotePrompt));
}

module.exports = { setup, bindings };
