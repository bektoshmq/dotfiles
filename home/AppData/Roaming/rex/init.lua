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

local function first_line(argv)
  local r = rex.exec(argv, { timeout = 5 })
  if r ~= nil and r.ok then
    return (r.stdout:match("[^\r\n]+"))
  end
end

local function exists(path)
  local f = io.open(path, "rb")
  if f == nil then return false end
  f:close()
  return true
end

-- The Rex server's PATH doesn't include mise's tools, so ask mise for
-- Neovim's full path, falling back to its shim.
local function find_nvim()
  local local_app_data = os.getenv("LOCALAPPDATA") or ""
  local candidates = {
    first_line({ "where.exe", "nvim" }),
    first_line({ "mise", "which", "nvim" }),
    first_line({ local_app_data .. "\\Microsoft\\WinGet\\Links\\mise.exe", "which", "nvim" }),
    local_app_data .. "\\mise\\shims\\nvim.exe",
  }
  for i = 1, 4 do
    local path = candidates[i]
    if path ~= nil and path ~= "" and exists(path) then return path end
  end
end

rex.action{
  name        = "scrollback",
  title       = "Open Scrollback in Neovim",
  description = "Open the focused pane's scrollback in Neovim, in a floating pane, to search, select and copy it.",
  category    = "Pane",
  keywords    = "copy mode select history vim float",
  run         = function(ctx)
    if ctx.block_id == nil then error("no focused pane", 0) end
    local nvim = find_nvim()
    if nvim == nil then error("nvim not found", 0) end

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
          command = { nvim, "-R", "+normal G",
                      "+autocmd VimLeave * call delete('" .. path .. "')", path },
        },
      } },
    }
    if lerr ~= nil then os.remove(path); error(lerr, 0) end
    return { block_id = result.block_ids[1] }
  end,
}

rex.bind("alt+[BracketLeft]", "scrollback")
