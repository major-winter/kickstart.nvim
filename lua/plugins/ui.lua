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
    -- Explicit fg/bg so the character under the block cursor stays readable
    Cursor = { fg = '#1d2021', bg = '#d65d0e', reverse = false },
    lCursor = { fg = '#1d2021', bg = '#d65d0e', reverse = false },
    TermCursor = { fg = '#1d2021', bg = '#d65d0e', reverse = false },
    -- which-key popup: lighter background + yellow frame so it stands out from the buffer and other floats
    WhichKeyNormal = { bg = '#504945' },
    -- Border drawn with half-block/quadrant glyphs: the glyph half is fg (yellow), the rest is bg (editor color), giving a half-cell yellow frame with chamfered corners
    WhichKeyBorder = { fg = '#fabd2f', bg = '#1d2021' },
    -- fidget notification dialog: vivid blue background with a yellow frame
    FidgetNormal = { fg = '#ebdbb2', bg = '#076678' },
    FidgetBorder = { fg = '#fabd2f', bg = '#076678' },
    FidgetTitle = { fg = '#fabd2f', bg = '#076678', bold = true },
    FidgetTask = { fg = '#ebdbb2', bg = '#076678' },
    WhichKeyTitle = { fg = '#fabd2f', bg = '#504945', bold = true },
  },
}
vim.o.background = 'dark'
vim.cmd.colorscheme 'gruvbox'

-- Show pending keybinds
require('which-key').setup {
  delay = 0,
  win = {
    row = 0.5, -- centered (fractions of the free space); the popup may cover the cursor
    col = 0.5,
    no_overlap = false,
    width = { min = 60, max = 100 }, -- fit the content instead of spanning the screen
    border = { '╭', '▄', '╮', '▌', '╯', '▀', '╰', '▐' }, -- clockwise from top-left; arc corners meet the outer edge of the half-block frame
  },
  icons = { mappings = vim.g.have_nerd_font },
  spec = vim.list_extend(require('config.keys').which_key_spec(), {
    { 'gr', group = 'LSP actions' },
    -- Rarely used: still mapped (navigation.lua), just not listed in the popup
    { '<leader>1', hidden = true },
    { '<leader>2', hidden = true },
    { '<leader>3', hidden = true },
    { '<leader>4', hidden = true },
  }),
}

require('config.keys').top('?', function() require('which-key').show { global = false } end, 'Buffer-local keymaps')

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
