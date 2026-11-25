-- Terminal & JSON output formatting helpers.

local json = require("json")

local M = {}

local ANSI = {
  reset = "\27[0m",
  bold = "\27[1m",
  dim = "\27[2m",
  green = "\27[32m",
  yellow = "\27[33m",
  red = "\27[31m",
  cyan = "\27[36m",
  blue = "\27[34m",
}

local function use_color()
  if os.getenv("NO_COLOR") then
    return false
  end
  return true
end

function M.color(name, text)
  if not use_color() or not ANSI[name] then
    return tostring(text)
  end
  return ANSI[name] .. tostring(text) .. ANSI.reset
end

function M.badge(status)
  if status == "ok" then
    return M.color("green", "[OK]  ")
  elseif status == "warn" then
    return M.color("yellow", "[WARN]")
  elseif status == "fail" then
    return M.color("red", "[FAIL]")
  elseif status == "skipped" then
    return M.color("dim", "[SKIP]")
  end
  return "[" .. tostring(status) .. "]"
end

function M.print_json(tbl)
  io.write(json.encode(tbl, true) .. "\n")
end

function M.pad_right(str, width)
  local s = tostring(str or "")
  if #s >= width then
    return s
  end
  return s .. string.rep(" ", width - #s)
end

return M
