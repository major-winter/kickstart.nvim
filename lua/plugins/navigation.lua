local gh = require('config.util').gh
local keys = require 'config.keys'

vim.pack.add {
  gh 'nvim-lua/plenary.nvim',
  gh 'MunifTanjim/nui.nvim',
  { src = gh 'nvim-neo-tree/neo-tree.nvim', version = vim.version.range '*' },
  { src = gh 'ThePrimeagen/harpoon', version = 'harpoon2' },
  gh 'folke/flash.nvim',
  gh 'folke/trouble.nvim',
  gh 'akinsho/toggleterm.nvim',
  gh 'christoomey/vim-tmux-navigator',
}

-- Seamless <C-hjkl> across nvim splits and tmux panes (falls back to plain window moves outside tmux)
vim.g.tmux_navigator_no_mappings = 1
vim.keymap.set('n', '<C-h>', '<cmd>TmuxNavigateLeft<CR>', { desc = 'Focus left window/pane', silent = true })
vim.keymap.set('n', '<C-j>', '<cmd>TmuxNavigateDown<CR>', { desc = 'Focus lower window/pane', silent = true })
vim.keymap.set('n', '<C-k>', '<cmd>TmuxNavigateUp<CR>', { desc = 'Focus upper window/pane', silent = true })
vim.keymap.set('n', '<C-l>', '<cmd>TmuxNavigateRight<CR>', { desc = 'Focus right window/pane', silent = true })

-- File tree
require('neo-tree').setup {
  filesystem = {
    follow_current_file = { enabled = true },
    filtered_items = { hide_dotfiles = false },
    window = { mappings = { ['\\'] = 'close_window' } },
  },
}
vim.keymap.set('n', '\\', '<cmd>Neotree toggle<CR>', { desc = 'Toggle file tree' })
keys.top('e', '<cmd>Neotree reveal<CR>', 'Reveal file in tree')

-- Harpoon: pin a few files and jump straight to them
local harpoon = require 'harpoon'
harpoon:setup()
keys.map('marks', 'a', function() harpoon:list():add() end, 'Add file to harpoon')
keys.map('marks', 'm', function() harpoon.ui:toggle_quick_menu(harpoon:list()) end, 'Harpoon menu')
for i = 1, 4 do
  keys.top(tostring(i), function() harpoon:list():select(i) end, 'Harpoon file ' .. i)
end

-- Flash: label any visible text and jump to it (not `s`, that is mini.surround)
require('flash').setup {}
keys.top('j', function() require('flash').jump() end, 'Flash jump', { mode = { 'n', 'x', 'o' } })
keys.top('J', function() require('flash').treesitter() end, 'Flash treesitter jump', { mode = { 'n', 'x', 'o' } })

-- Trouble: diagnostics / references / quickfix lists
require('trouble').setup {}
keys.map('diag', 'x', '<cmd>Trouble diagnostics toggle<CR>', 'Diagnostics (workspace)')
keys.map('diag', 'X', '<cmd>Trouble diagnostics toggle filter.buf=0<CR>', 'Diagnostics (buffer)')
keys.map('diag', 'r', '<cmd>Trouble lsp_references toggle<CR>', 'LSP references')
keys.map('diag', 's', '<cmd>Trouble symbols toggle focus=false<CR>', 'Symbols outline')
keys.map('diag', 'q', '<cmd>Trouble qflist toggle<CR>', 'Quickfix list')
keys.map('diag', 'l', '<cmd>Trouble loclist toggle<CR>', 'Location list')

-- Terminal
require('toggleterm').setup {
  direction = 'tab',
  size = 15,
  open_mapping = [[<C-\>]],
  float_opts = { border = 'curved' },
}
