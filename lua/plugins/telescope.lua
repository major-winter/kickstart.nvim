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
    prompt_prefix = '❯ ',
    selection_caret = '▌ ',
    sorting_strategy = 'ascending', -- best match on top, right below the prompt
    layout_config = { prompt_position = 'top' },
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

-- Find files inside one directory (starts at the current file's directory).
-- In the picker: <C-b> moves to the parent directory, <C-f> goes forward again (undoes <C-b>), <C-g> picks a subdirectory to move into.
-- <leader>sD starts at the directory step: search directories under cwd, <CR> finds files in one, <C-e> opens it in neo-tree.
local find_in_dir
local forward_dirs = {} -- directories left via <C-b>, most recent last
local function pick_subdir(dir)
  local action_state = require 'telescope.actions.state'
  local conf = require('telescope.config').values
  require('telescope.pickers')
    .new({}, {
      prompt_title = 'Directories in ' .. vim.fn.fnamemodify(dir, ':~') .. '  (<CR> files in it, <C-e> open in tree)',
      finder = require('telescope.finders').new_oneshot_job({ 'fd', '--type', 'd', '--hidden', '--exclude', '.git' }, { cwd = dir }),
      sorter = conf.generic_sorter {},
      attach_mappings = function(prompt_bufnr, map)
        actions.select_default:replace(function()
          local selection = action_state.get_selected_entry()
          actions.close(prompt_bufnr)
          if selection then
            forward_dirs = {}
            find_in_dir(vim.fs.joinpath(dir, selection[1]))
          end
        end)
        map({ 'i', 'n' }, '<C-e>', function()
          local selection = action_state.get_selected_entry()
          actions.close(prompt_bufnr)
          if selection then require('neo-tree.command').execute { action = 'focus', dir = vim.fs.joinpath(dir, selection[1]) } end
        end)
        return true
      end,
    })
    :find()
end

find_in_dir = function(dir)
  dir = vim.fs.normalize(dir)
  builtin.find_files {
    cwd = dir,
    prompt_title = 'Files in ' .. vim.fn.fnamemodify(dir, ':~') .. '  (<C-b> up, <C-f> forward, <C-g> into)',
    attach_mappings = function(_, map)
      map({ 'i', 'n' }, '<C-b>', function(prompt_bufnr)
        local parent = vim.fs.dirname(dir)
        if parent == dir then return end
        actions.close(prompt_bufnr)
        table.insert(forward_dirs, dir)
        find_in_dir(parent)
      end)
      map({ 'i', 'n' }, '<C-f>', function(prompt_bufnr)
        local next_dir = table.remove(forward_dirs)
        if not next_dir then return vim.notify('No forward directory', vim.log.levels.INFO) end
        actions.close(prompt_bufnr)
        find_in_dir(next_dir)
      end)
      map({ 'i', 'n' }, '<C-g>', function(prompt_bufnr)
        actions.close(prompt_bufnr)
        pick_subdir(dir)
      end)
      return true
    end,
  }
end

local function find_in_current_dir()
  local dir = vim.fn.expand '%:p:h'
  forward_dirs = {}
  find_in_dir(vim.fn.isdirectory(dir) == 1 and dir or vim.uv.cwd())
end

keys.top('<leader>', builtin.buffers, 'Find buffers')
keys.top(
  '/',
  function() builtin.current_buffer_fuzzy_find(require('telescope.themes').get_dropdown { winblend = 10, previewer = false }) end,
  'Fuzzy search in buffer'
)

search('f', builtin.find_files, 'Find files', { shortcut = 'f' })
search('d', find_in_current_dir, 'Files in directory')
search('D', function() pick_subdir(vim.uv.cwd()) end, 'Directories')
search('g', builtin.live_grep, 'Grep', { shortcut = 'F' })
search('w', builtin.grep_string, 'Current word', { mode = { 'n', 'v' } })
search('.', builtin.oldfiles, 'Recent files', { shortcut = '.' })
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

keys.map('git', 'C', builtin.git_commits, 'Browse commits')
keys.map('git', 'B', builtin.git_branches, 'Branches')
