-- Rex keys modelled on my old tmux config (main:tmux/tmux.conf), minus the
-- prefix: everything is on Alt, so Ctrl keys stay with the shell.
-- Docs: https://www.superlogical.com/rex/docs/customize/config

local TERMINAL = "com.superlogical.terminal"

-- Panes ---------------------------------------------------------------------
-- Alt+H/J/K/L move between panes, like vim-tmux-navigator. When Vim is in
-- front the key goes to it instead, and Vim's own mapping moves between its
-- splits and calls `rex focus` at the edge (nvim lua/config/keymaps.lua).
-- Alt+Shift+H/J/K/L resize.
local PASS_THROUGH = { nvim = true, vim = true, view = true }

local function in_front(block_id)
  local r = rex.block.call(TERMINAL, "process", { block_id = block_id })
  return r and r.foreground and r.foreground.name
end

for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("alt+" .. key, function(ctx)
    if ctx.block_id ~= nil and PASS_THROUGH[in_front(ctx.block_id) or ""] then
      return false -- not handled: the terminal gets the key
    end
    -- A key handler can't queue client actions, so ask the server directly.
    local _, err = rex.session.focus_direction{ session_id = ctx.session_id, direction = dir }
    if err ~= nil then error(err, 0) end
    return true
  end)
  rex.bind("alt+shift+" .. key, "pane.resize", { direction = dir })
end

rex.bind("alt+-", "pane.split", { direction = "down" })   -- split-window -v
rex.bind("alt+\\", "pane.split", { direction = "right" }) -- split-window -h
rex.bind("alt+x", "pane.close")
rex.bind("alt+z", "pane.zoom")
rex.bind("alt+=", "pane.balance")
rex.bind("alt+[", "pane.copy_mode")

-- Tabs (tmux windows) -------------------------------------------------------
for i = 1, 9 do
  rex.bind("alt+" .. i, "client.tab.goto", { index = i })
end
rex.bind("alt+c", "client.tab.new")
rex.bind("alt+p", "client.tab.previous")
rex.bind("alt+n", "client.tab.next")
rex.bind("alt+shift+,", "client.tab.move.backward") -- Alt+<
rex.bind("alt+shift+.", "client.tab.move.forward")  -- Alt+>
rex.bind("alt+,", "client.tab.rename")

-- Sessions ------------------------------------------------------------------
rex.bind("alt+s", "session.switch")          -- was the sesh picker
rex.bind("alt+o", "client.history.back")     -- was switch-client -l
rex.bind("alt+shift+p", "session.previous")
rex.bind("alt+shift+n", "session.next")

-- Alt+G: lazygit in a floating pane at the focused pane's directory
-- (was: display-popup -w80% -h80% -E lazygit).
rex.action{
  name     = "lazygit",
  title    = "Open lazygit",
  category = "Pane",
  run      = function(ctx)
    local dir
    if ctx.block_id ~= nil then
      local r = rex.block.call(TERMINAL, "pwd", { block_id = ctx.block_id })
      if r ~= nil and r.pwd ~= nil then
        dir = r.pwd:match("^file://[^/]*(/.*)$")
      end
    end
    local command = { "lazygit" }
    if dir ~= nil then command = { "lazygit", "-p", dir } end

    local window
    local placed = ctx.block_id and rex.session.describe_block{ block_id = ctx.block_id }
    if placed and placed.block then window = placed.block.window_id end

    local result, err = rex.session.new_layer{
      window_id = window,
      bounds    = { 0.1, 0.1, 0.8, 0.8 },
      focus     = true,
      layout    = { block = {
        flavor  = TERMINAL .. ".shell",
        label   = "lazygit",
        options = { command = command },
      } },
    }
    if err ~= nil then error(err, 0) end
    return { block_id = result.block_ids[1] }
  end,
}
rex.bind("alt+g", "lazygit")
