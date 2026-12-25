return {
  "neovim/nvim-lspconfig",
  dependencies = { "saghen/blink.cmp" },
  config = function()
    -- clangd = C/C++, hls = Haskell
    vim.lsp.enable({ "clangd", "hls" })
    vim.diagnostic.config({ virtual_text = true })

    vim.api.nvim_create_autocmd("LspAttach", {
      callback = function(args)
        local function map(keys, fn, desc)
          vim.keymap.set("n", keys, fn, { buffer = args.buf, desc = desc })
        end
        map("gd", vim.lsp.buf.definition, "Go to definition")
        map("<leader>x", vim.diagnostic.open_float, "Show error")
        map("<leader>f", vim.lsp.buf.format, "Format file")
      end,
    })
  end,
}
