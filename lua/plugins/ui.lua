local gh = require('config.util').gh

vim.pack.add {
  gh 'ellisonleao/gruvbox.nvim',
  gh 'folke/which-key.nvim',
  gh 'folke/todo-comments.nvim',
  gh 'lukas-reineke/indent-blankline.nvim',
  gh 'NMAC427/guess-indent.nvim',
  gh 'nvim-mini/mini.nvim',
}

-- Colorscheme
require('gruvbox').setup {
  contrast = 'hard',
  italic = { comments = true },
  overrides = {
    CursorLine = { bg = '#504945' }, -- bg2: easier to see than the default bg1
    CursorLineNr = { fg = '#fabd2f', bg = '#504945', bold = true },
  },
}
vim.o.background = 'dark'
vim.cmd.colorscheme 'gruvbox'

-- Show pending keybinds
require('which-key').setup {
  delay = 0,
  icons = { mappings = vim.g.have_nerd_font },
  spec = {
    { '<leader>b', group = '[B]uffer' },
    { '<leader>c', group = '[C]ode' },
    { '<leader>d', group = '[D]ebug' },
    { '<leader>g', group = '[G]it' },
    { '<leader>h', group = 'Git [H]unk', mode = { 'n', 'v' } },
    { '<leader>s', group = '[S]earch', mode = { 'n', 'v' } },
    { '<leader>S', group = '[S]ession' },
    { '<leader>t', group = '[T]oggle' },
    { '<leader>w', group = '[W]indow' },
    { '<leader>x', group = 'Trouble' },
    { '<leader><Tab>', group = 'Tabs' },
    { 'gr', group = 'LSP actions' },
  },
}

vim.keymap.set('n', '<leader>?', function() require('which-key').show { global = false } end, { desc = 'Buffer-local keymaps' })

require('guess-indent').setup {}
require('ibl').setup {}
require('todo-comments').setup { signs = false }
vim.keymap.set('n', ']t', function() require('todo-comments').jump_next() end, { desc = 'Next todo comment' })
vim.keymap.set('n', '[t', function() require('todo-comments').jump_prev() end, { desc = 'Previous todo comment' })

-- mini.nvim modules
if vim.g.have_nerd_font then
  require('mini.icons').setup()
  MiniIcons.mock_nvim_web_devicons() -- for plugins that expect nvim-web-devicons
end

-- Around/inside textobjects. `aa`/`ii` avoid clashing with built-in incremental selection
require('mini.ai').setup { n_lines = 500, mappings = { around_next = 'aa', inside_next = 'ii' } }
-- sa{motion}{char}, sd{char}, sr{old}{new}
require('mini.surround').setup()
require('mini.bufremove').setup()

local statusline = require 'mini.statusline'
statusline.setup { use_icons = vim.g.have_nerd_font }
---@diagnostic disable-next-line: duplicate-set-field
statusline.section_location = function() return '%2l:%-2v' end
