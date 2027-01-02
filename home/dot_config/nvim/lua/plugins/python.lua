return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        -- Installed and versioned via mise (dot_config/mise/config.toml), not Mason.
        ty = { mason = false },
        ruff = { mason = false },
      },
    },
  },
}
