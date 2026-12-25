local gh = require('config.util').gh

vim.pack.add {
  { src = gh 'L3MON4D3/LuaSnip', version = vim.version.range '2.*' },
  gh 'rafamadriz/friendly-snippets',
  { src = gh 'saghen/blink.cmp', version = vim.version.range '1.*' },
}

require('luasnip').setup {}
require('luasnip.loaders.from_vscode').lazy_load()

require('blink.cmp').setup {
  -- <Tab> accepts / jumps through snippets, <C-space> opens the menu, <C-e> hides it
  keymap = { preset = 'super-tab' },
  appearance = { nerd_font_variant = 'mono' },
  completion = {
    menu = {
      border = 'rounded',
      draw = {
        treesitter = { 'lsp' }, -- syntax colours in LSP entries
        columns = { { 'kind_icon' }, { 'label', 'label_description', gap = 1 }, { 'kind' } },
      },
    },
    documentation = { auto_show = false, auto_show_delay_ms = 500, window = { border = 'rounded' } },
  },
  sources = { default = { 'lsp', 'path', 'snippets', 'buffer' } },
  snippets = { preset = 'luasnip' },
  fuzzy = { implementation = 'prefer_rust_with_warning' }, -- prebuilt binary from the 1.* release; warns and falls back to Lua
  signature = { enabled = true },
}
