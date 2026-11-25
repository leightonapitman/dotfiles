-- `dotfiles status` implementation.
-- Reports JJ repo state, active OS & profile, resolved capabilities, and chezmoi drift.

local capabilities = require("capabilities")
local format = require("format")
local runner = require("runner")

local M = {}

local function inspect_jj(dotfiles_dir)
  local jj_bin = runner.which("jj")
  if not jj_bin then
    return { available = false, summary = "jj not found" }
  end
  local log_res = runner.exec(
    runner.quote(jj_bin)
      .. " --no-pager -R "
      .. runner.quote(dotfiles_dir)
      .. " log -r @ --no-graph -T 'change_id.short() ++ \" \" ++ description.first_line()'"
  )
  local st_res = runner.exec(
    runner.quote(jj_bin) .. " --no-pager -R " .. runner.quote(dotfiles_dir) .. " st"
  )
  local clean = st_res.ok and (st_res.output:find("The working copy has no changes", 1, true) ~= nil)
  return {
    available = true,
    clean = clean,
    change = log_res.ok and log_res.output or "unknown",
  }
end

local function inspect_chezmoi()
  local bin = runner.which("chezmoi")
  if not bin then
    return { available = false, in_sync = false, summary = "chezmoi not installed" }
  end
  local res = runner.exec(runner.quote(bin) .. " status")
  if not res.ok then
    return { available = true, in_sync = false, summary = "not initialized" }
  end
  local in_sync = (res.output == "")
  return {
    available = true,
    in_sync = in_sync,
    summary = in_sync and "in sync" or "drift detected",
    diff_files = in_sync and {} or res.output,
  }
end

function M.run(ctx, opts)
  local cfg = ctx.machine
  local jj_state = inspect_jj(ctx.dotfiles_dir)
  local chezmoi_state = inspect_chezmoi()

  local cap_list = {}
  for _, cap in ipairs(capabilities.ORDER) do
    local entry = cfg.capabilities[cap]
    table.insert(cap_list, {
      capability = cap,
      adapter = entry.adapter,
      mode = entry.mode,
    })
  end

  local payload = {
    version = 1,
    os = cfg.os,
    profile = cfg.profile,
    theme = cfg.theme,
    config_path = cfg.config_path,
    dotfiles_dir = ctx.dotfiles_dir,
    repo = jj_state,
    chezmoi = chezmoi_state,
    capabilities = cap_list,
  }

  if opts.json then
    format.print_json(payload)
  else
    io.write(format.color("bold", "Dotfiles Status") .. "\n")
    io.write("  Profile:  " .. format.color("cyan", cfg.profile) .. " (" .. cfg.os .. ")\n")
    io.write("  Theme:    " .. cfg.theme .. "\n")
    io.write("  Config:   " .. cfg.config_path .. "\n")
    io.write("  Repo:     " .. (jj_state.available and jj_state.change or jj_state.summary) .. "\n")
    io.write("  Chezmoi:  " .. chezmoi_state.summary .. "\n\n")
    io.write(format.color("bold", "Capabilities") .. "\n")
    for _, item in ipairs(cap_list) do
      local mode_color = item.mode == "managed" and "green"
        or (item.mode == "external" and "yellow" or "dim")
      io.write(string.format(
        "  %s %s %s\n",
        format.pad_right(item.capability, 12),
        format.pad_right(item.adapter, 16),
        format.color(mode_color, item.mode)
      ))
    end
  end

  local has_drift = (chezmoi_state.available and not chezmoi_state.in_sync)
  return has_drift and 1 or 0
end

return M
