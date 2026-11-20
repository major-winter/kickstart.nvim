local gh = require('config.util').gh

vim.pack.add { gh 'folke/persistence.nvim' }
require('persistence').setup {}

-- Sessions are saved per directory when you quit; restore with <leader>Sr
vim.keymap.set('n', '<leader>Sr', function() require('persistence').load() end, { desc = '[S]ession [r]estore (this dir)' })
vim.keymap.set('n', '<leader>Sl', function() require('persistence').load { last = true } end, { desc = '[S]ession restore [l]ast' })
vim.keymap.set('n', '<leader>Ss', function() require('persistence').select() end, { desc = '[S]ession [s]elect' })
vim.keymap.set('n', '<leader>Sx', function() require('persistence').stop() end, { desc = '[S]ession stop saving' })
