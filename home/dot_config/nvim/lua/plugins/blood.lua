return {
  -- Official Blood editor support: filetype detection, ftplugin, indent script,
  -- and Tree-sitter queries. The editor files live under editors/nvim in the
  -- blood repository, so add that directory to rtp explicitly.
  {
    "anomalyco/blood",
    lazy = false,
    init = function(plugin)
      vim.opt.rtp:append(plugin.dir .. "/editors/nvim")

      vim.filetype.add({
        extension = {
          blood = "blood",
        },
      })

      -- Register the generated parser repository with nvim-treesitter (main).
      vim.api.nvim_create_autocmd("User", {
        pattern = "TSUpdate",
        group = vim.api.nvim_create_augroup("blood_treesitter", { clear = true }),
        callback = function()
          require("nvim-treesitter.parsers").blood = {
            install_info = { url = "https://github.com/anomalyco/tree-sitter-blood" },
          }
        end,
      })
    end,
  },
  {
    "nvim-mini/mini.icons",
    opts = {
      extension = {
        blood = { glyph = "", hl = "MiniIconsRed" },
      },
      filetype = {
        blood = { glyph = "", hl = "MiniIconsRed" },
      },
    },
  },
}
