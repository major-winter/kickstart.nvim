local gh = require('config.util').gh

local plugins = {
  gh 'nvim-lua/plenary.nvim',
  gh 'nvim-telescope/telescope.nvim',
  gh 'nvim-telescope/telescope-ui-select.nvim',
}
if vim.fn.executable 'make' == 1 then table.insert(plugins, gh 'nvim-telescope/telescope-fzf-native.nvim') end
vim.pack.add(plugins)

local actions = require 'telescope.actions'
require('telescope').setup {
  defaults = {
    path_display = { 'truncate' },
    borderchars = { '─', '│', '─', '│', '╭', '╮', '╯', '╰' }, -- rounded corners
    mappings = {
      i = {
        ['<C-j>'] = actions.move_selection_next,
        ['<C-k>'] = actions.move_selection_previous,
        ['<C-q>'] = actions.smart_send_to_qflist + actions.open_qflist,
      },
    },
  },
  pickers = {
    find_files = { find_command = { 'rg', '--files', '--hidden', '--glob', '!**/.git/*' } },
  },
  extensions = {
    ['ui-select'] = { require('telescope.themes').get_dropdown() },
  },
}
pcall(require('telescope').load_extension, 'fzf')
pcall(require('telescope').load_extension, 'ui-select')

local builtin = require 'telescope.builtin'
local keys = require 'config.keys'
local function search(key, rhs, desc, opts) keys.map('search', key, rhs, desc, opts) end

keys.top('<leader>', builtin.buffers, 'Find buffers')
keys.top(
  '/',
  function() builtin.current_buffer_fuzzy_find(require('telescope.themes').get_dropdown { winblend = 10, previewer = false }) end,
  'Fuzzy search in buffer'
)

keys.top('f', builtin.find_files, 'Find files')
keys.top('F', builtin.live_grep, 'Grep')
keys.top('.', builtin.oldfiles, 'Recent files')

search('f', builtin.find_files, 'Files')
search('g', builtin.live_grep, 'Grep')
search('w', builtin.grep_string, 'Current word', { mode = { 'n', 'v' } })
search('.', builtin.oldfiles, 'Recent files')
search('r', builtin.resume, 'Resume last search')
search('h', builtin.help_tags, 'Help')
search('k', builtin.keymaps, 'Keymaps')
search('c', builtin.commands, 'Commands')
search('j', builtin.jumplist, 'Jumplist')
search('m', builtin.marks, 'Marks')
search('q', builtin.quickfix, 'Quickfix')
search('s', builtin.builtin, 'Telescope pickers')
search('t', '<cmd>TodoTelescope<CR>', 'Todo comments')
search('/', function() builtin.live_grep { grep_open_files = true, prompt_title = 'Live Grep in Open Files' } end, 'Grep in open files')
search('n', function() builtin.find_files { cwd = vim.fn.stdpath 'config', follow = true } end, 'Neovim config')

keys.map('git', 'c', builtin.git_commits, 'Commits')
keys.map('git', 'B', builtin.git_branches, 'Branches')
