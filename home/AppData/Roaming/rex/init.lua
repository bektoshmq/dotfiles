-- Rex configuration (read by the Rex server). Docs:
-- https://www.superlogical.com/rex/docs/customize/config

local TERMINAL = "com.superlogical.terminal"
local SHELL_FLAVOR = TERMINAL .. ".shell"
local CHUNK = 983040 -- the most format and blob_read return in one reply

-- Write a terminal's screen and scrollback to path, in chunks, since a long
-- scrollback doesn't fit in one reply.
local function save_scrollback(block_id, path)
  local r, err = rex.block.call(TERMINAL, "format",
    { block_id = block_id, trim = true, max_bytes = CHUNK })
  if r == nil then return err end

  local f, ferr = io.open(path, "wb")
  if f == nil then return ferr end
  f:write(r.content)
  local offset = #r.content
  while r.id ~= nil and not r.eof do
    local part, perr = rex.block.call(TERMINAL, "blob_read",
      { block_id = block_id, id = r.id, offset = offset, max_bytes = CHUNK })
    if part == nil then f:close(); return perr end
    f:write(part.data)
    offset = offset + #part.data
    r.eof = part.eof
  end
  f:close()
end

-- mise's `latest` link always points to the installed Neovim, so start it
-- directly: no lookup, and no shim (which adds ~0.4s to every start).
local NVIM = os.getenv("LOCALAPPDATA") .. "\\mise\\installs\\neovim\\latest\\bin\\nvim.exe"

rex.action{
  name        = "scrollback",
  title       = "Open Scrollback in Neovim",
  description = "Open the focused pane's scrollback in Neovim, in a floating pane, to search, select and copy it.",
  category    = "Pane",
  keywords    = "copy mode select history vim float",
  run         = function(ctx)
    if ctx.block_id == nil then error("no focused pane", 0) end

    local path = string.format("%s\\rex-scrollback-%d-%04d.txt",
      os.getenv("TEMP"), os.time(), math.random(0, 9999))
    local err = save_scrollback(ctx.block_id, path)
    if err ~= nil then os.remove(path); error(err, 0) end

    local window
    local placed = rex.session.describe_block{ block_id = ctx.block_id }
    if placed ~= nil and placed.block ~= nil then window = placed.block.window_id end

    local result, lerr = rex.session.new_layer{
      window_id = window,
      bounds    = { 0.05, 0.05, 0.9, 0.9 },
      focus     = true,
      layout    = { block = {
        flavor  = SHELL_FLAVOR,
        label   = "Scrollback",
        options = {
          shell   = "none",
          -- Neovim deletes the snapshot when it quits; the pane closes with it.
          command = { NVIM, "-R", "+normal G",
                      "+autocmd VimLeave * call delete('" .. path .. "')", path },
        },
      } },
    }
    if lerr ~= nil then os.remove(path); error(lerr, 0) end
    return { block_id = result.block_ids[1] }
  end,
}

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
