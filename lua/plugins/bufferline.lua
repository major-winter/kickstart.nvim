local gh = require('config.util').gh
local keys = require 'config.keys'

vim.pack.add {
  gh 'akinsho/bufferline.nvim',
}

require('bufferline').setup {
  options = {
    mode = 'buffers',
    always_show_bufferline = true,
    diagnostics = 'nvim_lsp',
    offsets = { { filetype = 'neo-tree', text = 'Files', highlight = 'Directory', separator = true } },
    close_command = function(n) require('mini.bufremove').delete(n) end,
  },
}

keys.map('buffer', 'p', '<cmd>BufferLinePick<CR>', 'Pick buffer')
keys.map('buffer', 'P', '<cmd>BufferLineTogglePin<CR>', 'Pin buffer')
