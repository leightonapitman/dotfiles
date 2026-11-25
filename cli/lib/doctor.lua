-- `dotfiles doctor` orchestrator.
-- Runs modular diagnostic probes with pcall isolation, respects profile/external boundaries,
-- supports --json, --cap <name>, --strict, and safe --fix remediation.

local capabilities = require("capabilities")
local format = require("format")
local runner = require("runner")

local M = {}

local PROBE_MODULES = {
  "drift",
  "packages",
  "shell",
  "vcs",
  "secrets",
  -- Phase 3 probes:
  -- "macos_defaults", "macos_permissions", "macos_hotkeys",
}

local function load_probe(name)
  local ok, mod = pcall(require, name)
  if ok and type(mod) == "table" and type(mod.run) == "function" then
    return mod
  end
  return nil
end

function M.run(ctx, opts)
  local cfg = ctx.machine
  local findings = {}

  -- Emit explicit `skipped` findings for disabled capabilities so profile exclusions are transparent.
  for _, cap in ipairs(capabilities.ORDER) do
    local entry = cfg.capabilities[cap]
    if (not opts.cap or opts.cap == cap) and entry.mode == "disabled" then
      table.insert(findings, {
        id = cap .. ".profile_disabled",
        capability = cap,
        status = "skipped",
        summary = string.format("Disabled by profile (%s)", cfg.profile),
        auto_fixable = false,
      })
    end
  end

  -- Execute registered probes with pcall isolation.
  for _, name in ipairs(PROBE_MODULES) do
    local probe = load_probe(name)
    if probe then
      local cap = probe.capability or "core"
      local cap_cfg = cfg.capabilities[cap]
      local cap_disabled = cap_cfg and cap_cfg.mode == "disabled"
      local matches_filter = (not opts.cap) or (opts.cap == cap)

      if matches_filter and not cap_disabled then
        local ok, results = pcall(probe.run, ctx)
        if ok and type(results) == "table" then
          for _, finding in ipairs(results) do
            if (not opts.cap) or (finding.capability == opts.cap) then
              table.insert(findings, finding)
            end
          end
        else
          table.insert(findings, {
            id = "probe." .. name .. ".error",
            capability = cap,
            status = "fail",
            summary = "Diagnostic probe crashed: " .. tostring(results),
            auto_fixable = false,
          })
        end
      end
    end
  end

  -- Optional safe auto-remediation (--fix), never mutating external capabilities.
  if opts.fix then
    for _, f in ipairs(findings) do
      if (f.status == "warn" or f.status == "fail") and f.auto_fixable and f.fix_cmd then
        local cap_cfg = cfg.capabilities[f.capability]
        if cap_cfg and cap_cfg.mode == "external" then
          f.hint = "ERR_EXTERNAL_MUTATION_BLOCKED: capability is external (company/MDM-managed); skipping --fix"
        else
          local fix_res = runner.exec(f.fix_cmd)
          if fix_res.ok then
            f.status = "ok"
            f.summary = f.summary .. " (fixed)"
          else
            f.hint = "Auto-fix failed: " .. fix_res.output
          end
        end
      end
    end
  end

  local summary = { ok = 0, warn = 0, fail = 0, skipped = 0 }
  for _, f in ipairs(findings) do
    if summary[f.status] ~= nil then
      summary[f.status] = summary[f.status] + 1
    end
  end

  local payload = {
    version = 1,
    os = cfg.os,
    profile = cfg.profile,
    summary = summary,
    findings = findings,
  }

  if opts.json then
    format.print_json(payload)
  else
    io.write(string.format(
      "%s (%s / %s)\n\n",
      format.color("bold", "Dotfiles Doctor"),
      cfg.profile,
      cfg.os
    ))
    for _, f in ipairs(findings) do
      io.write(string.format(
        "  %s %s %s\n",
        format.badge(f.status),
        format.pad_right("[" .. f.capability .. "]", 12),
        f.summary
      ))
      if f.status == "warn" or f.status == "fail" then
        if f.expected ~= nil and f.actual ~= nil then
          io.write(string.format(
            "         %s expected=%s actual=%s\n",
            format.color("dim", "diff:"),
            tostring(f.expected),
            tostring(f.actual)
          ))
        elseif f.actual ~= nil then
          io.write("         " .. format.color("dim", "actual: ") .. tostring(f.actual) .. "\n")
        end
        if f.cause then
          io.write("         " .. format.color("dim", "cause: ") .. f.cause .. "\n")
        end
        if f.hint then
          io.write("         " .. format.color("cyan", "hint:  ") .. f.hint .. "\n")
        end
      end
    end
    io.write(string.format(
      "\nSummary: %d ok, %d warn, %d fail, %d skipped\n",
      summary.ok,
      summary.warn,
      summary.fail,
      summary.skipped
    ))
  end

  if summary.fail > 0 then
    return 1
  elseif opts.strict and summary.warn > 0 then
    return 2
  end
  return 0
end

return M
