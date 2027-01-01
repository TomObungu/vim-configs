return {
  -- 1. Mason (Package manager for LSPs)
  {
    "williamboman/mason.nvim",
    config = function()
      require("mason").setup()
    end,
  },

  -- 2. Bridge between Mason and Neovim's LSP
  {
    "williamboman/mason-lspconfig.nvim",
    dependencies = { "williamboman/mason.nvim", "neovim/nvim-lspconfig" },
    config = function()
      require("mason-lspconfig").setup({
        ensure_installed = { "jdtls" },
      })
    end,
  },

  -- 3. Dedicated Java LSP extension
  {
    "mfussenegger/nvim-jdtls",
    ft = "java",
  },
}
