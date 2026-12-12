local gh = require('config.util').gh
local keys = require 'config.keys'

vim.pack.add {
  gh '2KAbhishek/seeker.nvim',
}

require('seeker').setup { picker_provider = 'telescope' }

keys.map('search', 'a', '<cmd>Seeker files<CR>', 'Seeker files')
keys.map('search', 'e', '<cmd>Seeker git_files<CR>', 'Seeker git files')
keys.map('search', 'x', '<cmd>Seeker grep<CR>', 'Seeker grep')
