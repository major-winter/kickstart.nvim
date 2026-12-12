local gh = require('config.util').gh
local keys = require 'config.keys'

vim.pack.add { gh 'lewis6991/gitsigns.nvim', gh 'tpope/vim-fugitive' }

require('gitsigns').setup {
  signs = {
    add = { text = '+' },
    change = { text = '~' },
    delete = { text = '_' },
    topdelete = { text = '‾' },
    changedelete = { text = '~' },
  },
  numhl = true, -- color the line number of changed lines
  on_attach = function(bufnr)
    local gs = require 'gitsigns'
    local function map(mode, lhs, rhs, desc) vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc }) end
    local function kmap(group, mode, key, rhs, desc) keys.map(group, key, rhs, desc, { mode = mode, buffer = bufnr }) end

    -- Navigation (keeps native behaviour inside diff windows)
    map('n', ']c', function()
      if vim.wo.diff then
        vim.cmd.normal { ']c', bang = true }
      else
        gs.nav_hunk 'next'
      end
    end, 'Next git hunk')
    map('n', '[c', function()
      if vim.wo.diff then
        vim.cmd.normal { '[c', bang = true }
      else
        gs.nav_hunk 'prev'
      end
    end, 'Previous git hunk')

    -- Hunk actions
    kmap('hunk', 'n', 's', gs.stage_hunk, 'Stage hunk')
    kmap('hunk', 'n', 'r', gs.reset_hunk, 'Reset hunk')
    kmap('hunk', 'v', 's', function() gs.stage_hunk { vim.fn.line '.', vim.fn.line 'v' } end, 'Stage hunk')
    kmap('hunk', 'v', 'r', function() gs.reset_hunk { vim.fn.line '.', vim.fn.line 'v' } end, 'Reset hunk')
    kmap('hunk', 'n', 'S', gs.stage_buffer, 'Stage buffer')
    kmap('hunk', 'n', 'R', gs.reset_buffer, 'Reset buffer')
    kmap('hunk', 'n', 'p', gs.preview_hunk, 'Preview hunk')
    kmap('hunk', 'n', 'i', gs.preview_hunk_inline, 'Preview hunk inline')
    kmap('hunk', 'n', 'b', function() gs.blame_line { full = true } end, 'Blame line')
    kmap('git', 'n', 'd', gs.diffthis, 'Diff file against index')
    kmap('git', 'n', 'D', function() gs.diffthis '@' end, 'Diff file against last commit')
    kmap('hunk', 'n', 'q', gs.setqflist, 'Hunks in this file to quickfix')
    kmap('hunk', 'n', 'Q', function() gs.setqflist 'all' end, 'Hunks in repo to quickfix')

    -- Toggles and text object
    kmap('toggle', 'n', 'w', gs.toggle_word_diff, 'Git word diff')
    -- Cycle the changes view: off -> inline -> split -> off
    local function inline_on() return require('gitsigns.config').config.linehl end
    local function set_inline(on)
      if inline_on() ~= on then
        gs.toggle_linehl(on)
        gs.toggle_deleted(on)
      end
    end
    local function close_split()
      for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win)):match '^gitsigns://' then vim.api.nvim_win_close(win, true) end
      end
      vim.cmd 'diffoff!'
    end
    kmap('toggle', 'n', 'c', function()
      if vim.wo.diff or vim.b.gitsigns_split then
        close_split() -- split -> off
        vim.b.gitsigns_split = false
      elseif inline_on() then
        gs.diffthis() -- inline -> split (before toggling off: toggling refreshes the base text)
        vim.defer_fn(function() set_inline(false) end, 300)
        vim.b.gitsigns_split = true
      else
        set_inline(true) -- off -> inline
      end
    end, 'Git changes view (off / inline / split)')

    map({ 'o', 'x' }, 'ih', gs.select_hunk, 'Select hunk')
  end,
}

-- Fugitive
keys.top('G', '<cmd>Git<CR>', 'Git status')
keys.map('git', 's', '<cmd>Git<CR>', 'Status')
keys.map('git', 'b', '<cmd>Git blame<CR>', 'Blame file')
keys.map('git', 'l', '<cmd>Git log --oneline<CR>', 'Log')
keys.map('git', 'm', '<cmd>Git commit<CR>', 'Commit changes')
keys.map('git', 'a', '<cmd>Git commit --amend<CR>', 'Amend commit')
keys.map('git', 'p', '<cmd>Git push<CR>', 'Push')
keys.map('git', 'P', '<cmd>Git pull<CR>', 'Pull')
keys.map('git', 'e', '<cmd>Git fetch --all --prune<CR>', 'Fetch')
keys.map('git', 'z', function() require('telescope.builtin').git_stash() end, 'Stash')

-- Diffview: review a branch, resolve conflicts, browse file history
vim.pack.add { gh 'sindrets/diffview.nvim' }

-- Label each diff window so it's obvious which side is which
local function diff_label(bufnr)
  local name = vim.api.nvim_buf_get_name(bufnr)
  if not name:match '^diffview://' then return '%#DiffAdd# WORKING TREE %#Normal# your file on disk (editable)' end
  local stage = name:match '/:(%d):/'
  if stage == '0' then return '%#DiffChange# INDEX %#Normal# staged version (edit + :w stages)' end
  if stage then return '%#DiffText# CONFLICT :' .. stage .. ': %#Normal# ' .. ({ ['1'] = 'common ancestor', ['2'] = 'ours', ['3'] = 'theirs' })[stage] end
  local rev = name:match '^diffview://.-/%.git/([%x]+)/'
  if rev then return '%#DiffDelete# COMMIT ' .. rev:sub(1, 7) .. ' %#Normal# read-only' end
  return '%#DiffText# ' .. vim.fn.fnamemodify(name, ':t')
end

require('diffview').setup {
  hooks = {
    diff_buf_win_enter = function(bufnr, winid) vim.wo[winid].winbar = diff_label(bufnr) end,
  },
}
keys.map('git', 'v', '<cmd>DiffviewOpen<CR>', 'Open Diffview')
keys.map('git', 'q', '<cmd>DiffviewClose<CR>', 'Close Diffview')
keys.map('git', 'f', '<cmd>DiffviewFileHistory %<CR>', 'File history')
keys.map('git', 'F', '<cmd>DiffviewFileHistory<CR>', 'Repo history')
