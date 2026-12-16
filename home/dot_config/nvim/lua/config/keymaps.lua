-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

local function toggle_root_terminal()
  local terminal = vim.b.snacks_terminal
  local cwd = (vim.bo.filetype == "snacks_terminal" and terminal and terminal.cwd) or LazyVim.root()
  Snacks.terminal(nil, { cwd = cwd })
end

vim.keymap.set({ "n", "t" }, "<C-/>", toggle_root_terminal, { desc = "Terminal (Root Dir)" })
vim.keymap.set({ "n", "t" }, "<C-_>", toggle_root_terminal, { desc = "which_key_ignore" })
vim.keymap.set("n", "<leader>ft", toggle_root_terminal, { desc = "Terminal (Root Dir)" })

-- Alt+H/J/K/L move between Neovim splits and, at the edge, on to the next
-- Rex pane, the way vim-tmux-navigator did with tmux. Rex passes these keys
-- to Neovim when it's in front (see ~/.config/rex/init.lua).
local function navigate(wincmd, direction)
  return function()
    local before = vim.api.nvim_get_current_win()
    vim.cmd.wincmd(wincmd)
    if vim.api.nvim_get_current_win() == before and vim.env.REX_BLOCK then
      vim.system({ "rex", "focus", direction })
    end
  end
end

for key, nav in pairs({
  h = { "h", "left" },
  j = { "j", "down" },
  k = { "k", "up" },
  l = { "l", "right" },
}) do
  vim.keymap.set("n", "<M-" .. key .. ">", navigate(nav[1], nav[2]),
    { desc = "Go to the " .. nav[2] .. " split or Rex pane" })
end
