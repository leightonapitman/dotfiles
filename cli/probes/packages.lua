-- Packages & PATH shadowing diagnostic probe.

local runner = require("runner")

local M = {}

M.capability = "packages"

local CORE_BINS = {
  "nvim",
  "fzf",
  "rg",
  "fd",
  "zoxide",
  "bat",
  "eza",
  "delta",
  "jq",
  "mise",
}

-- System binaries that commonly shadow Homebrew versions if PATH order is wrong.
local SHADOW_CHECK_BINS = { "git", "zsh", "curl" }

function M.run(ctx)
  local findings = {}
  local cap_cfg = ctx.machine.capabilities.packages or {}
  local is_external = (cap_cfg.mode == "external")

  -- 1. Check core CLI toolkit presence
  local missing = {}
  for _, bin in ipairs(CORE_BINS) do
    if not runner.which(bin) then
      table.insert(missing, bin)
    end
  end

  if #missing == 0 then
    table.insert(findings, {
      id = "packages.core_clis",
      capability = "packages",
      status = "ok",
      summary = string.format("All %d core CLI tools installed", #CORE_BINS),
      auto_fixable = false,
    })
  else
    table.insert(findings, {
      id = "packages.core_clis",
      capability = "packages",
      status = "warn",
      summary = "Missing core CLI tools: " .. table.concat(missing, ", "),
      expected = "All core CLI tools on PATH",
      actual = #missing .. " missing",
      cause = "Brewfile.core has not been applied yet",
      hint = is_external
          and "packages.mode is external; install missing tools via your company-approved method"
        or ("Run `brew bundle --file=" .. ctx.dotfiles_dir .. "/adapters/macos/Brewfile.core`"),
      fix_cmd = "brew bundle --file=" .. runner.quote(ctx.dotfiles_dir .. "/adapters/macos/Brewfile.core"),
      auto_fixable = not is_external,
    })
  end

  -- 2. Check PATH shadowing on macOS (Homebrew binary installed, but /usr/bin wins on PATH)
  if ctx.machine.os == "macos" then
    local shadowed = {}
    for _, bin in ipairs(SHADOW_CHECK_BINS) do
      local brew_path = "/opt/homebrew/bin/" .. bin
      local brew_exists = runner.exec("test -x " .. runner.quote(brew_path)).ok
      if brew_exists then
        local active = runner.exec("command -v " .. runner.quote(bin))
        if active.ok and active.output:match("^/usr/bin/") then
          table.insert(shadowed, string.format("%s (%s shadows %s)", bin, active.output, brew_path))
        end
      end
    end

    if #shadowed == 0 then
      table.insert(findings, {
        id = "packages.path_shadowing",
        capability = "packages",
        status = "ok",
        summary = "No Homebrew binaries shadowed by /usr/bin",
        auto_fixable = false,
      })
    else
      table.insert(findings, {
        id = "packages.path_shadowing",
        capability = "packages",
        status = "warn",
        summary = "PATH shadowing detected: " .. table.concat(shadowed, "; "),
        cause = "/usr/bin appears before /opt/homebrew/bin in PATH",
        hint = "Ensure /opt/homebrew/bin precedes /usr/bin in ~/.zshrc or local.d/",
        auto_fixable = false,
      })
    end
  end

  return findings
end

return M
