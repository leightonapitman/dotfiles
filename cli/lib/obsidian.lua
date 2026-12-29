-- Helpers for resolving Obsidian vaults and safely opening files in Obsidian.
-- Prevents opening `obsidian://open?path=...` for files outside any registered vault.

local runner = require("runner")

local M = {}

local function trim(s)
  return (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function url_encode(str)
  return (str:gsub("([^%w%-_%.~])", function(c)
    return string.format("%%%02X", c:byte())
  end))
end

local function is_macos()
  local res = runner.exec("uname -s")
  return res.ok and trim(res.output) == "Darwin"
end

--- Return true if `file_path` is inside a registered Obsidian vault.
--- On macOS, requires a verified entry in ~/Library/Application Support/obsidian/obsidian.json
--- so unregistered copies of a vault folder are never sent to Obsidian.
function M.is_in_registered_vault(file_path)
  if not file_path or file_path == "" or not is_macos() then
    return false
  end
  local py = [[
import json, os, sys
target = os.path.realpath(sys.argv[1])
cfg = os.path.expanduser("~/Library/Application Support/obsidian/obsidian.json")
if not os.path.isfile(cfg):
    sys.exit(1)
try:
    with open(cfg, "r", encoding="utf-8") as f:
        data = json.load(f)
except Exception:
    sys.exit(1)
for v in (data.get("vaults") or {}).values():
    vp = v.get("path")
    if not vp:
        continue
    vr = os.path.realpath(vp)
    if target == vr or target.startswith(vr + os.sep):
        sys.exit(0)
sys.exit(1)
]]
  local res = runner.exec("python3 -c " .. runner.quote(py) .. " " .. runner.quote(file_path))
  return res.ok
end

--- Safely open `file_path` in Obsidian if and only if it belongs to a registered vault.
--- Otherwise falls back to MDHero (if installed on macOS) or $EDITOR.
--- Returns: mode ("obsidian" | "mdhero" | "editor"), nil  OR  nil, err_message.
function M.open_file(file_path)
  if is_macos() and runner.exec("test -d /Applications/Obsidian.app").ok and M.is_in_registered_vault(file_path) then
    local rp = runner.exec("python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' " .. runner.quote(file_path))
    local abs = (rp.ok and trim(rp.output) ~= "") and trim(rp.output) or file_path
    local res = runner.exec("open " .. runner.quote("obsidian://open?path=" .. url_encode(abs)))
    if not res.ok then
      return nil, "failed to open in Obsidian: " .. tostring(res.output)
    end
    return "obsidian", nil
  end

  if is_macos() and runner.exec("test -d /Applications/MDHero.app").ok then
    local res = runner.exec("open -a MDHero " .. runner.quote(file_path))
    if not res.ok then
      return nil, "failed to open in MDHero: " .. tostring(res.output)
    end
    return "mdhero", nil
  end

  local editor = os.getenv("EDITOR") or "nvim"
  local status = os.execute(runner.quote(editor) .. " " .. runner.quote(file_path))
  if status ~= 0 and status ~= true then
    return nil, "failed to open in editor (" .. editor .. ")"
  end
  return "editor", nil
end

return M
