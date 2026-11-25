-- Drift & repository health probe (Phase 0 baseline).
-- Checks chezmoi availability/drift and JJ repository cleanliness.

local runner = require("runner")

local M = {}

M.capability = "core"

function M.run(ctx)
  local findings = {}

  -- 1. Check chezmoi binary & drift
  local chezmoi_bin = runner.which("chezmoi")
  if not chezmoi_bin then
    table.insert(findings, {
      id = "core.chezmoi.installed",
      capability = "core",
      status = "warn",
      summary = "chezmoi is not installed on PATH",
      expected = "chezmoi binary available",
      actual = "not found",
      cause = "Bootstrap has not been run yet or Homebrew bin is not on PATH",
      hint = "Install chezmoi via Homebrew (`brew install chezmoi`) or run `./bootstrap.sh`",
      fix_cmd = "brew install chezmoi",
      auto_fixable = false,
    })
  else
    table.insert(findings, {
      id = "core.chezmoi.installed",
      capability = "core",
      status = "ok",
      summary = "chezmoi available (" .. chezmoi_bin .. ")",
      auto_fixable = false,
    })

    local status_res = runner.exec(runner.quote(chezmoi_bin) .. " status")
    if status_res.ok and status_res.output == "" then
      table.insert(findings, {
        id = "core.chezmoi.drift",
        capability = "core",
        status = "ok",
        summary = "Managed configs are in sync with chezmoi source",
        auto_fixable = false,
      })
    elseif status_res.ok then
      table.insert(findings, {
        id = "core.chezmoi.drift",
        capability = "core",
        status = "warn",
        summary = "Unapplied chezmoi config drift detected",
        actual = status_res.output,
        cause = "Source templates or target files changed since last apply",
        hint = "Inspect with `chezmoi diff` and apply with `dotfiles apply`",
        fix_cmd = "chezmoi apply",
        auto_fixable = false,
      })
    else
      table.insert(findings, {
        id = "core.chezmoi.drift",
        capability = "core",
        status = "warn",
        summary = "chezmoi is not initialized for this machine yet",
        actual = status_res.output,
        hint = "Initialize with `chezmoi init --source " .. ctx.dotfiles_dir .. "`",
        auto_fixable = false,
      })
    end
  end

  -- 2. Check JJ repo state
  local jj_bin = runner.which("jj")
  if not jj_bin then
    table.insert(findings, {
      id = "core.jj.installed",
      capability = "vcs",
      status = "warn",
      summary = "jj binary not found",
      hint = "Install jj via mise (`mise install`) or Homebrew (`brew install jj`)",
      auto_fixable = false,
    })
  else
    local st = runner.exec(
      runner.quote(jj_bin) .. " --no-pager -R " .. runner.quote(ctx.dotfiles_dir) .. " st"
    )
    if st.ok then
      local clean = st.output:find("The working copy has no changes", 1, true) ~= nil
      table.insert(findings, {
        id = "core.repo.jj_status",
        capability = "vcs",
        status = "ok",
        summary = clean and "Dotfiles JJ working copy is clean" or "Dotfiles JJ working copy has active edits",
        auto_fixable = false,
      })
    else
      table.insert(findings, {
        id = "core.repo.jj_status",
        capability = "vcs",
        status = "warn",
        summary = "Unable to inspect JJ status in " .. ctx.dotfiles_dir,
        actual = st.output,
        auto_fixable = false,
      })
    end
  end

  return findings
end

return M
