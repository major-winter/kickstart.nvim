local gh = require('config.util').gh
local keys = require 'config.keys'

vim.pack.add { gh 'lewis6991/gitsigns.nvim', gh 'tpope/vim-fugitive' }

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

-- Windows of the current tabpage that are part of a Diffview diff
local function diff_wins()
  local wins = {}
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.wo[win].diff then table.insert(wins, win) end
  end
  return wins
end

local function label_windows()
  for _, win in ipairs(diff_wins()) do
    vim.wo[win].winbar = diff_label(vim.api.nvim_win_get_buf(win))
  end
end

-- Stage / unstage the current line (or visual selection) from inside Diffview.
-- Changes list (INDEX | WORKING TREE): `stage` copies lines into the index.
-- Staged changes list (HEAD | INDEX): `unstage` restores the HEAD version of lines in the index.
-- Either way the index buffer is written, which updates the git index.
---@param action 'stage'|'unstage'
local function change_lines(action)
  local cur = vim.api.nvim_get_current_win()
  local wins = diff_wins()
  if #wins ~= 2 then return vim.notify('Open a file diff in Diffview first', vim.log.levels.WARN) end
  local other = wins[1] == cur and wins[2] or wins[1]
  local function name(win) return vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win)) end
  local function is_index(win) return name(win):match '/:0:/' ~= nil end
  local function is_worktree(win) return not name(win):match '^diffview://' end

  local index_win = is_index(cur) and cur or is_index(other) and other or nil
  if not index_win then return vim.notify('No index side here; pick a file from Changes or Staged changes', vim.log.levels.WARN) end
  local worktree_win = (is_worktree(cur) and cur) or (is_worktree(other) and other) or nil
  if action == 'stage' and not worktree_win then return vim.notify('Already staged. Use <leader>hu to unstage lines', vim.log.levels.INFO) end
  if action == 'unstage' and worktree_win then return vim.notify('These changes are not staged. Open Staged changes to unstage lines', vim.log.levels.INFO) end

  local first, last = vim.fn.line '.', vim.fn.line '.'
  if vim.fn.mode():match '[vV\22]' then
    first, last = math.min(vim.fn.line 'v', vim.fn.line '.'), math.max(vim.fn.line 'v', vim.fn.line '.')
    vim.cmd 'normal! \27'
  end
  local range = first .. ',' .. last
  local other_buf = vim.api.nvim_win_get_buf(other)
  if cur == index_win then
    vim.cmd(range .. 'diffget ' .. other_buf) -- pull from working tree (stage) or HEAD (unstage)
  else
    vim.cmd(range .. 'diffput ' .. other_buf) -- push working-tree lines into the index
  end
  vim.api.nvim_win_call(index_win, function() vim.cmd 'silent write' end)
  vim.cmd 'diffupdate'
  -- Diffview refreshes asynchronously after the write; put the cursor back afterwards
  local keep = { cur, vim.api.nvim_win_get_cursor(cur) }
  vim.defer_fn(function()
    if vim.api.nvim_win_is_valid(keep[1]) then pcall(vim.api.nvim_win_set_cursor, keep[1], keep[2]) end
  end, 400)
end

local function in_diffview()
  local ok, lib = pcall(require, 'diffview.lib')
  return ok and lib.get_current_view() ~= nil and vim.wo.diff
end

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

    -- gitsigns does nothing (silently) when the cursor is not on a changed line: say so instead
    local function cursor_on_hunk()
      local line = vim.fn.line '.'
      for _, hunk in ipairs(gs.get_hunks(bufnr) or {}) do
        local first = math.max(hunk.added.start, 1)
        local last = first + math.max(hunk.added.count, 1) - 1 -- a pure deletion is marked on one line
        if line >= first and line <= last then return true end
      end
      return false
    end
    local function on_hunk(action)
      return function()
        if cursor_on_hunk() then return action() end
        vim.notify('No change on this line. ]c / [c jump to the next / previous change', vim.log.levels.INFO)
      end
    end

    -- Hunk actions
    -- Inside a Diffview diff window these act on the index buffer instead (see change_lines)
    kmap('hunk', 'n', 's', function()
      if in_diffview() then
        change_lines 'stage'
      else
        gs.stage_hunk()
      end
    end, 'Stage hunk')
    kmap('hunk', 'n', 'u', function()
      if in_diffview() then
        change_lines 'unstage'
      else
        gs.stage_hunk()
      end -- gitsigns toggles: staging a staged hunk unstages it
    end, 'Unstage hunk')
    kmap('hunk', 'n', 'r', on_hunk(gs.reset_hunk), 'Reset hunk')
    kmap('hunk', 'v', 's', function()
      if in_diffview() then
        change_lines 'stage'
      else
        gs.stage_hunk { vim.fn.line '.', vim.fn.line 'v' }
      end
    end, 'Stage hunk')
    kmap('hunk', 'v', 'u', function()
      if in_diffview() then
        change_lines 'unstage'
      else
        gs.stage_hunk { vim.fn.line '.', vim.fn.line 'v' }
      end
    end, 'Unstage hunk')
    kmap('hunk', 'v', 'r', function() gs.reset_hunk { vim.fn.line '.', vim.fn.line 'v' } end, 'Reset hunk')
    kmap('hunk', 'n', 'S', gs.stage_buffer, 'Stage buffer')
    kmap('hunk', 'n', 'R', gs.reset_buffer, 'Reset buffer')
    kmap('hunk', 'n', 'p', on_hunk(gs.preview_hunk), 'Preview hunk')
    kmap('hunk', 'n', 'i', on_hunk(gs.preview_hunk_inline), 'Preview hunk inline')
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

-- Buffers gitsigns does not attach to (untracked files, files outside a repo, special buffers) would otherwise do
-- nothing on <leader>h*; gitsigns' buffer-local maps override these wherever it attaches.
local function hunks_unavailable()
  vim.notify('No git hunks in this buffer: the file is not tracked by git (git add it first) or not in a repo', vim.log.levels.INFO)
end
for _, key in ipairs { 's', 'u', 'r' } do
  keys.map('hunk', key, hunks_unavailable, 'Unavailable: not tracked by git', { mode = { 'n', 'x' } })
end
for _, key in ipairs { 'S', 'R', 'p', 'i', 'b', 'q', 'Q' } do
  keys.map('hunk', key, hunks_unavailable, 'Unavailable: not tracked by git')
end

-- Fugitive
keys.map('git', 's', '<cmd>Git<CR>', 'Git status', { shortcut = 'G' })
keys.map('git', 'b', '<cmd>Git blame<CR>', 'Blame file')
keys.map('git', 'l', '<cmd>Git log --oneline<CR>', 'Log')
keys.map('git', 'c', '<cmd>Git commit<CR>', 'Commit changes')
keys.map('git', 'a', '<cmd>Git commit --amend<CR>', 'Amend commit')
-- Ask first: push is one Shift away from pull and can't be undone locally
keys.map('git', 'p', function()
  local root = vim.fn.FugitiveWorkTree()
  if root == '' then return vim.notify('Not in a git repository', vim.log.levels.WARN) end
  local function git(...)
    local result = vim.system({ 'git', '-C', root, ... }, { text = true }):wait()
    return result.code == 0 and vim.trim(result.stdout) or nil
  end
  local target = git('rev-parse', '--abbrev-ref', '@{push}')
  local question = 'Push?' -- no push target known (e.g. a new branch): git push itself explains what to do
  if target then
    local ahead = tonumber(git('rev-list', '--count', '@{push}..HEAD')) or 0
    question = ('Push %d commit%s to %s?'):format(ahead, ahead == 1 and '' or 's', target)
  end
  if vim.fn.confirm(question, '&Yes\n&No', 2) == 1 then vim.cmd 'Git push' end
end, 'Push (asks first)')
keys.map('git', 'P', '<cmd>Git pull<CR>', 'Pull')
keys.map('git', 'e', '<cmd>Git fetch --all --prune<CR>', 'Fetch')
keys.map('git', 'z', function() require('telescope.builtin').git_stash() end, 'Stash')

-- Diffview: review a branch, resolve conflicts, browse file history
vim.pack.add { gh 'sindrets/diffview.nvim' }

require('diffview').setup {
  hooks = {
    diff_buf_win_enter = function(bufnr, winid)
      vim.wo[winid].winbar = diff_label(bufnr)
      vim.wo[winid].foldenable = false -- show the whole file; Diffview re-folds unchanged lines after every refresh (toggle with zi)
      vim.schedule(label_windows) -- re-apply once the layout has settled
      -- Virtual buffers (index / HEAD) have no gitsigns; real files get these keys from gitsigns' on_attach
      if vim.api.nvim_buf_get_name(bufnr):match '^diffview://' then
        local o = { mode = { 'n', 'x' }, buffer = bufnr }
        keys.map('hunk', 's', function() change_lines 'stage' end, 'Stage lines (Diffview)', o)
        keys.map('hunk', 'u', function() change_lines 'unstage' end, 'Unstage lines (Diffview)', o)
      end
    end,
  },
}
vim.api.nvim_create_autocmd({ 'WinEnter', 'BufWinEnter' }, {
  group = vim.api.nvim_create_augroup('user-diffview-labels', { clear = true }),
  desc = 'Label Diffview windows',
  callback = function()
    if require('diffview.lib').get_current_view() then label_windows() end
  end,
})
keys.map('git', 'v', '<cmd>DiffviewOpen<CR>', 'Open Diffview')
keys.map('git', 'q', '<cmd>DiffviewClose<CR>', 'Close Diffview')
keys.map('git', 'f', '<cmd>DiffviewFileHistory %<CR>', 'File history')
keys.map('git', 'F', '<cmd>DiffviewFileHistory<CR>', 'Repo history')
