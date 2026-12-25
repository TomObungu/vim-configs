return {
  "saghen/blink.cmp",
  version = "1.*",
  opts = {
    -- <Tab>/<S-Tab> or <C-n>/<C-p> to move, <CR> to accept
    keymap = {
      preset = "enter",
      ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
      ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
    },
    completion = { documentation = { auto_show = true } },
    signature = { enabled = true },
    sources = { default = { "lsp", "path", "snippets", "buffer" } },
  },
}
