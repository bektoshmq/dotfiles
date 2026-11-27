-- On Omarchy, lua/plugins/theme.lua picks the colorscheme so Neovim follows
-- desktop-wide theme changes. That file only exists on Linux (see
-- .chezmoiignore), so stay out of its way there.
if vim.uv.os_uname().sysname == "Linux" then
  return {}
end

-- Elsewhere, match Rex's Merino palettes (GitHub's Primer colors) and follow
-- the terminal's light/dark mode, which Neovim reads into 'background'.
local function github_theme(background)
  return background == "light" and "github_light_default" or "github_dark_default"
end

return {
  { "projekt0n/github-nvim-theme", name = "github-theme", lazy = true, priority = 1000 },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function()
        vim.cmd.colorscheme(github_theme(vim.o.background))
        vim.api.nvim_create_autocmd("OptionSet", {
          pattern = "background",
          group = vim.api.nvim_create_augroup("github_theme_follow_terminal", { clear = true }),
          callback = function()
            -- Setting 'background' reloads the current theme, which sets
            -- 'background' back to its own. Use the value that was asked for.
            local theme = github_theme(vim.v.option_new)
            if vim.g.colors_name ~= theme then
              vim.cmd.colorscheme(theme)
              -- Keep Rex's own background showing through, as at startup.
              vim.cmd.source(vim.fn.stdpath("config") .. "/plugin/after/transparency.lua")
            end
          end,
        })
      end,
    },
  },
}
