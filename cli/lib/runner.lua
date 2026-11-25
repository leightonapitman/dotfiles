-- Safe subprocess execution helpers for LuaJIT.

local M = {}

local function shell_quote(s)
  return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

M.quote = shell_quote

--- Run a shell command and capture stdout (stderr merged) + exit code.
function M.exec(cmd)
  -- Append a sentinel with the exit code so we capture it reliably across Lua 5.1/LuaJIT.
  local marker = "__DOTFILES_EXIT__:"
  local wrapped = string.format("(%s) 2>&1; printf '\\n%s%%d\\n' $?", cmd, marker)
  local handle = io.popen(wrapped, "r")
  if not handle then
    return { ok = false, code = 127, output = "failed to spawn process" }
  end
  local raw = handle:read("*a") or ""
  handle:close()

  local body, code_str = raw:match("^(.*)\n" .. marker .. "(%d+)\n?$")
  if not code_str then
    return { ok = false, code = 1, output = raw }
  end
  local code = tonumber(code_str) or 1
  -- Trim single trailing newline for convenience.
  body = body:gsub("\n$", "")
  return {
    ok = (code == 0),
    code = code,
    output = body,
  }
end

--- Locate an executable on PATH or common macOS tool directories.
function M.which(bin)
  local res = M.exec("command -v " .. shell_quote(bin))
  if res.ok and res.output ~= "" then
    return res.output
  end
  local home = os.getenv("HOME") or ""
  local fallbacks = {
    "/opt/homebrew/bin/" .. bin,
    "/usr/local/bin/" .. bin,
    home .. "/.local/share/mise/shims/" .. bin,
    home .. "/.local/bin/" .. bin,
  }
  for _, path in ipairs(fallbacks) do
    local check = M.exec("test -x " .. shell_quote(path))
    if check.ok then
      return path
    end
  end
  return nil
end

return M
