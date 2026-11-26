-- Rex configuration (read by the Rex server). Docs:
-- https://www.superlogical.com/rex/docs/customize/config

local TERMINAL = "com.superlogical.terminal"
local SHELL_FLAVOR = TERMINAL .. ".shell"

-- On Windows the server always starts pwsh for new terminals and has no
-- setting to change that, so splits name the shell explicitly. Tabs opened
-- from the app follow its own default_shell setting instead.
local SHELL = "nu"

local SPLITS = {
  right = { direction = "horizontal", side = "after" },
  left  = { direction = "horizontal", side = "before" },
  down  = { direction = "vertical",   side = "after" },
  up    = { direction = "vertical",   side = "before" },
}

rex.action{
  name        = "nu_split",
  title       = "Split Pane (Nushell)",
  description = "Split the focused pane with a Nushell terminal in its directory.",
  category    = "Pane",
  args        = { direction = "string?" },
  run         = function(ctx, args)
    local where = SPLITS[args.direction or "right"]
    if where == nil then
      error("direction must be right, left, down or up", 0)
    end

    local options = { shell = SHELL }
    if ctx.block_id ~= nil then
      local r = rex.block.call(TERMINAL, "pwd", { block_id = ctx.block_id })
      if r ~= nil and r.pwd ~= nil and r.pwd ~= "" then
        options.cwd = r.pwd
      end
    end

    local result, err = rex.session.new_split{
      anchor_id = ctx.block_id,
      direction = where.direction,
      side      = where.side,
      layout    = rex.layout.block{ flavor = SHELL_FLAVOR, options = options },
      focus     = true,
    }
    if err ~= nil then error(err, 0) end
    return { block_id = result.block_ids[1] }
  end,
}

-- The app's own split shortcuts (pane_split:right / :down in its settings).
rex.bind("cmd+d", "nu_split", { direction = "right" })
rex.bind("shift+cmd+d", "nu_split", { direction = "down" })
