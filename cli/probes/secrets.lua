-- Secrets diagnostic probe: supports both Bitwarden (`bw`) and 1Password (`op`) adapters.

local runner = require("runner")

local M = {}

M.capability = "secrets"

local function check_ssh_agent(findings, label, expected_sock, enable_hint)
  local sock_exists = runner.exec("test -S " .. runner.quote(expected_sock)).ok
  local current_sock = os.getenv("SSH_AUTH_SOCK") or ""

  if not sock_exists then
    table.insert(findings, {
      id = "secrets.ssh_agent.socket",
      capability = "secrets",
      status = "warn",
      summary = label .. " SSH agent socket not found",
      expected = expected_sock,
      actual = "missing",
      cause = label .. " SSH Agent is disabled or the desktop app is not running",
      hint = enable_hint,
      auto_fixable = false,
    })
  elseif current_sock == expected_sock then
    table.insert(findings, {
      id = "secrets.ssh_agent.socket",
      capability = "secrets",
      status = "ok",
      summary = "SSH_AUTH_SOCK points to " .. label .. " SSH agent",
      auto_fixable = false,
    })
  else
    table.insert(findings, {
      id = "secrets.ssh_agent.socket",
      capability = "secrets",
      status = "warn",
      summary = "SSH_AUTH_SOCK is not pointing to " .. label .. " SSH agent",
      expected = expected_sock,
      actual = current_sock ~= "" and current_sock or "(unset)",
      cause = "macOS default ssh-agent or a shell script overrode SSH_AUTH_SOCK",
      hint = "Ensure 05-secrets.zsh is sourced and no local script overwrites SSH_AUTH_SOCK",
      auto_fixable = false,
    })
  end
end

local function probe_bitwarden(ctx, cap_cfg, findings)
  local bw_bin = runner.which("bw")
  if not bw_bin then
    table.insert(findings, {
      id = "secrets.bw.installed",
      capability = "secrets",
      status = "warn",
      summary = "Bitwarden CLI (`bw`) not installed",
      hint = cap_cfg.mode == "external"
          and "secrets.mode is external; install Bitwarden CLI via your approved method"
        or "Install via Homebrew (`brew install bitwarden-cli`)",
      fix_cmd = "brew install bitwarden-cli",
      auto_fixable = false,
    })
  else
    table.insert(findings, {
      id = "secrets.bw.installed",
      capability = "secrets",
      status = "ok",
      summary = "Bitwarden CLI available (" .. bw_bin .. ")",
      auto_fixable = false,
    })

    local st = runner.exec(runner.quote(bw_bin) .. " status")
    if st.ok and st.output:find('"status":"unlocked"', 1, true) then
      table.insert(findings, {
        id = "secrets.bw.status",
        capability = "secrets",
        status = "ok",
        summary = "Bitwarden vault is unlocked",
        auto_fixable = false,
      })
    elseif st.ok and st.output:find('"status":"locked"', 1, true) then
      table.insert(findings, {
        id = "secrets.bw.status",
        capability = "secrets",
        status = "warn",
        summary = "Bitwarden vault is locked",
        hint = "Run `export BW_SESSION=$(bw unlock --raw)` when applying secret templates",
        auto_fixable = false,
      })
    else
      table.insert(findings, {
        id = "secrets.bw.status",
        capability = "secrets",
        status = "warn",
        summary = "Bitwarden CLI is not logged in",
        hint = "Run `bw login` to authenticate your Bitwarden account",
        auto_fixable = false,
      })
    end
  end

  if ctx.machine.os == "macos" then
    local home = os.getenv("HOME") or ""
    check_ssh_agent(
      findings,
      "Bitwarden",
      home .. "/.bitwarden-ssh-agent.sock",
      "Enable Bitwarden Desktop → Settings → Enable SSH agent"
    )
  end
end

local function probe_1password(ctx, cap_cfg, findings)
  local op_bin = runner.which("op")
  if not op_bin then
    table.insert(findings, {
      id = "secrets.op.installed",
      capability = "secrets",
      status = "warn",
      summary = "1Password CLI (`op`) not installed",
      hint = cap_cfg.mode == "external"
          and "secrets.mode is external; install 1Password CLI via your company-approved catalog"
        or "Install via Homebrew (`brew install --cask 1password-cli`)",
      auto_fixable = false,
    })
  else
    table.insert(findings, {
      id = "secrets.op.installed",
      capability = "secrets",
      status = "ok",
      summary = "1Password CLI available (" .. op_bin .. ")",
      auto_fixable = false,
    })

    local acct = runner.exec(runner.quote(op_bin) .. " account list --format=json")
    if acct.ok and acct.output ~= "" and acct.output ~= "[]" then
      table.insert(findings, {
        id = "secrets.op.accounts",
        capability = "secrets",
        status = "ok",
        summary = "1Password CLI has configured account(s)",
        auto_fixable = false,
      })
    else
      table.insert(findings, {
        id = "secrets.op.accounts",
        capability = "secrets",
        status = "warn",
        summary = "1Password CLI has no active account or desktop app integration is off",
        hint = "Enable 1Password Settings → Developer → Integrate with 1Password CLI, or run `op signin`",
        auto_fixable = false,
      })
    end
  end

  if ctx.machine.os == "macos" then
    local home = os.getenv("HOME") or ""
    check_ssh_agent(
      findings,
      "1Password",
      home .. "/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock",
      "Enable 1Password Settings → Developer → Use the SSH agent"
    )
  end
end

function M.run(ctx)
  local findings = {}
  local cap_cfg = ctx.machine.capabilities.secrets or {}
  if cap_cfg.adapter == "bitwarden" then
    probe_bitwarden(ctx, cap_cfg, findings)
  elseif cap_cfg.adapter == "1password" then
    probe_1password(ctx, cap_cfg, findings)
  end
  return findings
end

return M
