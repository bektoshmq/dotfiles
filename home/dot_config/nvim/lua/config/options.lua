-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

vim.opt.relativenumber = true
vim.g.autoformat = false
-- Python: ty for types/LSP, ruff for lint/format (LazyVim lang.python extra).
vim.g.lazyvim_python_lsp = "ty"
vim.opt.guicursor = ""
-- No colored bar across the cursor's row, whatever the theme. Only the line
-- number of that row stays highlighted.
vim.opt.cursorlineopt = "number"

if vim.fn.has("win32") == 1 then
  if vim.fn.exepath("nu") ~= "" then
    vim.opt.shell = "nu"
  end
end

vim.filetype.add({
  extension = {
    h = "c", -- Force .h files to be treated as C, not cpp
  },
})
