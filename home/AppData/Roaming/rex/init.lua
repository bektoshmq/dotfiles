-- Rex configuration (read by the Rex server). Docs:
-- https://www.superlogical.com/rex/docs/customize/config

local TERMINAL = "com.superlogical.terminal"
local SHELL_FLAVOR = TERMINAL .. ".shell"

-- mise's `latest` link always points to the installed Neovim, so start it
-- directly: no lookup, and no shim (which adds ~0.4s to every start).
local NVIM = os.getenv("LOCALAPPDATA") .. "\\mise\\installs\\neovim\\latest\\bin\\nvim.exe"

-- Keys (ported from the Windows client's config.ini)
-- Session picker
rex.unbind("alt+k") -- default
rex.bind("alt+s", "session.switch")

-- Tab rename
rex.bind("f2", "client.tab.rename")
rex.bind("alt+r", "client.tab.rename")

-- Go to tab 1-8, and the last tab
for i = 1, 8 do
  rex.unbind("ctrl+shift+" .. i) -- default
  rex.bind("alt+" .. i, "client.tab.goto", { index = i })
end
rex.unbind("ctrl+shift+9") -- default tab_select_last
rex.bind("alt+9", "client.tab.goto", { index = -1 })

-- Cleared pane shortcuts
rex.unbind("alt+d") -- Split Pane Right
rex.unbind("alt+]") -- Next Pane
rex.unbind("alt+[") -- Previous Pane

-- Pane focus: Alt+H/J/K/L instead of the default Alt+arrows
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.unbind("alt+" .. dir) -- default
  rex.bind("alt+" .. key, "pane.focus." .. dir)
end

-- Neovim runs this when the scratchpad opens: each :w copies the buffer to the
-- clipboard (trailing newlines trimmed, so a paste into a shell doesn't run
-- it), and quitting deletes the file. :q! leaves the clipboard as it was.
local SCRATCH_LUA = [[
local p = vim.fn.expand('%:p')
vim.bo.filetype = 'text'
vim.api.nvim_create_autocmd('BufWritePost', { buffer = 0, callback = function()
  vim.fn.system({ 'powershell.exe', '-NoProfile', '-NonInteractive', '-Command',
    "Set-Clipboard -Value ([IO.File]::ReadAllText('" .. p .. "').TrimEnd())" })
  vim.notify('Copied to clipboard')
end })
vim.api.nvim_create_autocmd('VimLeave', { callback = function() os.remove(p) end })
]]

rex.action{
  name        = "scratchpad",
  title       = "Open Scratchpad in Neovim",
  description = "Open an empty Neovim scratchpad in a floating pane. Saving copies the text to the clipboard.",
  category    = "Pane",
  keywords    = "clipboard edit paste vim float scratch notes",
  run         = function(ctx)

    local path = string.format("%s\\rex-scratch-%d-%04d.txt",
      os.getenv("TEMP"), os.time(), math.random(0, 9999))

    local window
    if ctx.block_id ~= nil then
      local placed = rex.session.describe_block{ block_id = ctx.block_id }
      if placed ~= nil and placed.block ~= nil then window = placed.block.window_id end
    end

    local result, lerr = rex.session.new_layer{
      window_id = window,
      bounds    = { 0.15, 0.15, 0.7, 0.7 },
      focus     = true,
      layout    = { block = {
        flavor  = SHELL_FLAVOR,
        label   = "Scratchpad",
        options = {
          shell   = "none",
          command = { NVIM, "+lua " .. SCRATCH_LUA, path },
        },
      } },
    }
    if lerr ~= nil then os.remove(path); error(lerr, 0) end
    return { block_id = result.block_ids[1] }
  end,
}
