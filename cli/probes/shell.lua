-- Shell diagnostic probe: Zsh, HISTFILE writability, SHARE_HISTORY, and fzf.

local runner = require("runner")

local M = {}

M.capability = "shell"

function M.run(_ctx)
  local findings = {}

  -- 1. Zsh availability
  local zsh_bin = runner.which("zsh")
  if not zsh_bin then
    table.insert(findings, {
      id = "shell.zsh.installed",
      capability = "shell",
      status = "fail",
      summary = "zsh binary not found",
      auto_fixable = false,
    })
    return findings
  end

  table.insert(findings, {
    id = "shell.zsh.installed",
    capability = "shell",
    status = "ok",
    summary = "zsh available (" .. zsh_bin .. ")",
    auto_fixable = false,
  })

  -- 2. HISTFILE parent directory / writability
  local home = os.getenv("HOME") or ""
  local state_home = os.getenv("XDG_STATE_HOME") or (home .. "/.local/state")
  local histfile = os.getenv("HISTFILE") or (state_home .. "/zsh/history")
  local histdir = histfile:match("^(.*)/[^/]+$") or state_home

  local dir_ok = runner.exec("test -d " .. runner.quote(histdir) .. " && test -w " .. runner.quote(histdir)).ok
  if dir_ok then
    table.insert(findings, {
      id = "shell.history.writable",
      capability = "shell",
      status = "ok",
      summary = "History directory is writable (" .. histdir .. ")",
      auto_fixable = false,
    })
  else
    table.insert(findings, {
      id = "shell.history.writable",
      capability = "shell",
      status = "warn",
      summary = "History directory missing or not writable: " .. histdir,
      expected = "Writable directory at " .. histdir,
      actual = "missing or read-only",
      cause = "Zsh history config has not run yet or permissions are restricted",
      hint = "Create directory with `mkdir -p " .. histdir .. "` or run `dotfiles doctor --fix`",
      fix_cmd = "mkdir -p " .. runner.quote(histdir),
      auto_fixable = true,
    })
  end

  -- 3. fzf availability for Ctrl-R history search
  local fzf_bin = runner.which("fzf")
  if fzf_bin then
    table.insert(findings, {
      id = "shell.fzf.installed",
      capability = "shell",
      status = "ok",
      summary = "fzf available for Ctrl-R history search (" .. fzf_bin .. ")",
      auto_fixable = false,
    })
  else
    table.insert(findings, {
      id = "shell.fzf.installed",
      capability = "shell",
      status = "warn",
      summary = "fzf not installed (Ctrl-R fuzzy history disabled)",
      hint = "Install fzf via Homebrew (`brew install fzf`)",
      fix_cmd = "brew install fzf",
      auto_fixable = false,
    })
  end

  return findings
end

return M
