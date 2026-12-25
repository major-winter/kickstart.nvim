local gh = require('config.util').gh
local keys = require 'config.keys'
local palette = require 'config.palette'

vim.pack.add {
  gh 'akinsho/bufferline.nvim',
}

-- Same language as the statusline: quiet tabs, the active one on the soft bar with a coloured ▌ edge
local active = { bg = palette.bar }
local function on_bar(fg, extra) return vim.tbl_extend('force', active, { fg = fg }, extra or {}) end

require('bufferline').setup {
  highlights = {
    fill = { bg = 'NONE' },
    background = { fg = palette.dim, bg = 'NONE' },
    buffer_visible = { fg = palette.subtle, bg = 'NONE' },
    buffer_selected = on_bar(palette.text, { bold = true, italic = false }),
    indicator_selected = on_bar(palette.yellow),
    modified = { fg = palette.orange, bg = 'NONE' },
    modified_visible = { fg = palette.orange, bg = 'NONE' },
    modified_selected = on_bar(palette.orange),
    duplicate = { fg = palette.faint, bg = 'NONE' },
    duplicate_visible = { fg = palette.faint, bg = 'NONE' },
    duplicate_selected = on_bar(palette.dim),
    separator = { fg = palette.bar, bg = 'NONE' },
    separator_visible = { fg = palette.bar, bg = 'NONE' },
    separator_selected = on_bar(palette.bar),
  },
  options = {
    mode = 'buffers',
    always_show_bufferline = true,
    diagnostics = 'nvim_lsp',
    indicator = { style = 'icon', icon = '▌' },
    show_buffer_close_icons = false, -- close with <leader>bd
    show_close_icon = false,
    offsets = { { filetype = 'neo-tree', text = 'Files', highlight = 'Directory', separator = true } },
    close_command = function(n) require('mini.bufremove').delete(n) end,
  },
}

keys.map('buffer', 'p', '<cmd>BufferLinePick<CR>', 'Pick buffer')
keys.map('buffer', 'P', '<cmd>BufferLineTogglePin<CR>', 'Pin buffer')
