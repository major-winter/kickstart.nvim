local gh = require('config.util').gh
local map = vim.keymap.set

vim.pack.add {
  gh 'nvim-lua/plenary.nvim',
  gh 'MunifTanjim/nui.nvim',
  { src = gh 'nvim-neo-tree/neo-tree.nvim', version = vim.version.range '*' },
  { src = gh 'ThePrimeagen/harpoon', version = 'harpoon2' },
  gh 'folke/flash.nvim',
  gh 'folke/trouble.nvim',
  gh 'akinsho/toggleterm.nvim',
}

-- File tree
require('neo-tree').setup {
  filesystem = {
    follow_current_file = { enabled = true },
    filtered_items = { hide_dotfiles = false },
    window = { mappings = { ['\\'] = 'close_window' } },
  },
}
map('n', '\\', '<cmd>Neotree toggle<CR>', { desc = 'Toggle file tree' })
map('n', '<leader>e', '<cmd>Neotree reveal<CR>', { desc = 'Reveal file in tree' })

-- Harpoon: pin a few files and jump straight to them
local harpoon = require 'harpoon'
harpoon:setup()
map('n', '<leader>a', function() harpoon:list():add() end, { desc = 'Harpoon [A]dd file' })
map('n', '<C-e>', function() harpoon.ui:toggle_quick_menu(harpoon:list()) end, { desc = 'Harpoon menu' })
for i = 1, 4 do
  map('n', '<leader>' .. i, function() harpoon:list():select(i) end, { desc = 'Harpoon file ' .. i })
end

-- Flash: label any visible text and jump to it (not `s`, that is mini.surround)
require('flash').setup {}
map({ 'n', 'x', 'o' }, '<leader>j', function() require('flash').jump() end, { desc = 'Flash [J]ump' })
map({ 'n', 'x', 'o' }, '<leader>J', function() require('flash').treesitter() end, { desc = 'Flash treesitter [J]ump' })

-- Trouble: diagnostics / references / quickfix lists
require('trouble').setup {}
map('n', '<leader>xx', '<cmd>Trouble diagnostics toggle<CR>', { desc = 'Diagnostics (workspace)' })
map('n', '<leader>xX', '<cmd>Trouble diagnostics toggle filter.buf=0<CR>', { desc = 'Diagnostics (buffer)' })
map('n', '<leader>xr', '<cmd>Trouble lsp_references toggle<CR>', { desc = 'LSP references' })
map('n', '<leader>xs', '<cmd>Trouble symbols toggle focus=false<CR>', { desc = 'Symbols outline' })
map('n', '<leader>xq', '<cmd>Trouble qflist toggle<CR>', { desc = 'Quickfix list' })
map('n', '<leader>xl', '<cmd>Trouble loclist toggle<CR>', { desc = 'Location list' })

-- Terminal
require('toggleterm').setup {
  direction = 'tab',
  size = 15,
  open_mapping = [[<C-\>]],
  float_opts = { border = 'curved' },
}
