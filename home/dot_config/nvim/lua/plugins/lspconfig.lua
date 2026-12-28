return {
  "neovim/nvim-lspconfig",
  opts = {
    inlay_hints = { enabled = false },
    servers = {
      blood = {
        enabled = vim.fn.executable("blood") == 1,
        cmd = { "blood", "lsp" },
        filetypes = { "blood" },
        root_markers = { "workspace.blood", "package.blood", ".git" },
        workspace_required = false,
      },
      lua_ls = {
        settings = {
          Lua = {
            workspace = {
              library = {
                vim.fn.expand("~/.local/share/prise/lua"),
                "/usr/share/hypr/stubs",
              },
            },
          },
        },
      },
      clangd = {
        cmd = {
          "clangd",
          "--header-insertion=never",
        },
      },
    },
  },
}
