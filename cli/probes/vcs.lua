-- VCS diagnostic probe: JJ, Git, conf.d layering, identity, and SSH signing.

local runner = require("runner")

local M = {}

M.capability = "vcs"

function M.run(ctx)
  local findings = {}

  -- 1. JJ binary & identity check
  local jj_bin = runner.which("jj")
  if not jj_bin then
    table.insert(findings, {
      id = "vcs.jj.installed",
      capability = "vcs",
      status = "fail",
      summary = "jj binary not found on PATH",
      hint = "Install jj via mise (`mise install`) or Homebrew (`brew install jj`)",
      auto_fixable = false,
    })
  else
    local ver = runner.exec(runner.quote(jj_bin) .. " --version")
    table.insert(findings, {
      id = "vcs.jj.installed",
      capability = "vcs",
      status = "ok",
      summary = "jj available (" .. (ver.ok and ver.output or jj_bin) .. ")",
      auto_fixable = false,
    })

    local name_res = runner.exec(runner.quote(jj_bin) .. " config get user.name")
    local email_res = runner.exec(runner.quote(jj_bin) .. " config get user.email")
    if name_res.ok and name_res.output ~= "" and email_res.ok and email_res.output ~= "" then
      table.insert(findings, {
        id = "vcs.jj.identity",
        capability = "vcs",
        status = "ok",
        summary = string.format("jj identity configured (%s <%s>)", name_res.output, email_res.output),
        auto_fixable = false,
      })
    else
      table.insert(findings, {
        id = "vcs.jj.identity",
        capability = "vcs",
        status = "warn",
        summary = "jj user.name or user.email is not configured",
        cause = "Identity not yet set in ~/.config/jj/conf.d/99-local.toml or ~/.config/jj/config.toml",
        hint = "Set [user] name and email in untracked ~/.config/jj/conf.d/99-local.toml",
        auto_fixable = false,
      })
    end
  end

  -- 2. Git binary check
  local git_bin = runner.which("git")
  if git_bin then
    table.insert(findings, {
      id = "vcs.git.installed",
      capability = "vcs",
      status = "ok",
      summary = "git available (" .. git_bin .. ")",
      auto_fixable = false,
    })
  else
    table.insert(findings, {
      id = "vcs.git.installed",
      capability = "vcs",
      status = "fail",
      summary = "git binary not found",
      auto_fixable = false,
    })
  end

  -- 3. 1Password SSH signing binary check (macOS when secrets active)
  local secrets_cfg = ctx.machine.capabilities.secrets or {}
  if ctx.machine.os == "macos" and secrets_cfg.mode ~= "disabled" and secrets_cfg.adapter == "1password" then
    local sign_bin = "/Applications/1Password.app/Contents/MacOS/op-ssh-sign"
    if runner.exec("test -x " .. runner.quote(sign_bin)).ok then
      table.insert(findings, {
        id = "vcs.signing.op_ssh_sign",
        capability = "vcs",
        status = "ok",
        summary = "1Password op-ssh-sign binary present",
        auto_fixable = false,
      })
    else
      table.insert(findings, {
        id = "vcs.signing.op_ssh_sign",
        capability = "vcs",
        status = "warn",
        summary = "1Password op-ssh-sign not found at " .. sign_bin,
        cause = "1Password desktop app is not installed or is installed in a non-standard path",
        hint = "Install 1Password desktop app or disable SSH commit signing in 99-local.toml",
        auto_fixable = false,
      })
    end
  end

  return findings
end

return M
