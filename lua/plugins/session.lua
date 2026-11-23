local gh = require('config.util').gh

vim.pack.add { gh 'folke/persistence.nvim' }
require('persistence').setup {}

-- Sessions are saved per directory when you quit; restore with <leader>Sr
require('config.keys').map('session', 'r', function() require('persistence').load() end, 'Restore session (this dir)')
require('config.keys').map('session', 'l', function() require('persistence').load { last = true } end, 'Restore last session')
require('config.keys').map('session', 's', function() require('persistence').select() end, 'Select session')
require('config.keys').map('session', 'x', function() require('persistence').stop() end, 'Stop saving session')
