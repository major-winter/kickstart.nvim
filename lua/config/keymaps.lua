-- Global keymaps. Plugin-specific maps live next to their plugin in lua/plugins.
-- <leader> maps go through config.keys (groups + top-level whitelist); the rest use vim.keymap.set.
local map = vim.keymap.set
local keys = require 'config.keys'

-- Basics
map('n', '<Esc>', '<cmd>nohlsearch<CR>', { desc = 'Clear search highlight' })
map({ 'n', 'i', 'x' }, '<C-s>', '<cmd>write<CR><Esc>', { desc = 'Save file' })
map('n', 'Q', '<Nop>') -- no Ex mode
map('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

-- `gr` is Neovim's built-in "virtual replace char", and also the prefix of the LSP maps (grr, gra, grn, ...). If the second key
-- arrives after 'timeoutlen' (or no such map exists in this buffer), Neovim falls back to the built-in and the next key replaces
-- the character under the cursor. Take over `gr`: wait for the next key as long as it takes, run the matching `gr*` map, and
-- never replace a character. Plain `r` is untouched.
map('n', 'gr', function()
  local c = vim.fn.getcharstr()
  local m = vim.fn.maparg('gr' .. c, 'n', false, true)
  if m.callback then
    m.callback()
  elseif m.rhs and m.rhs ~= '' then
    vim.api.nvim_feedkeys(vim.keycode(m.rhs), 'm', false)
  end
end, { desc = 'LSP prefix (never replaces a character)' })

-- Wrapped lines: move by screen line unless a count is given
map({ 'n', 'x' }, 'j', "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })
map({ 'n', 'x' }, 'k', "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })

-- Disable mouse wheel scrolling (clicking and selecting still work)
for _, k in ipairs { 'Up', 'Down', 'Left', 'Right' } do
  map({ 'n', 'i', 'v', 'x', 'o', 't' }, '<ScrollWheel' .. k .. '>', '<Nop>')
  map({ 'n', 'i', 'v', 'x', 'o', 't' }, '<S-ScrollWheel' .. k .. '>', '<Nop>')
  map({ 'n', 'i', 'v', 'x', 'o', 't' }, '<C-ScrollWheel' .. k .. '>', '<Nop>')
end

-- Keep the cursor centered while scrolling/searching
-- Each map runs as one command, so the scroll animation (plugins/animate.lua) sees a single jump. When a key is pressed again
-- mid-animation, continue from where the running one would have ended: otherwise holding <C-d> loses distance.
local heading -- { win, buf, view } of the last jump
local function centered(motion)
  return function()
    local win, buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
    local animating = _G.MiniAnimate and MiniAnimate.is_active 'scroll'
    if animating and heading and heading.win == win and heading.buf == buf then vim.fn.winrestview(heading.view) end
    local count = vim.v.count > 0 and vim.v.count or ''
    local ok, err = pcall(vim.cmd, 'normal! ' .. count .. vim.keycode(motion))
    if not ok then vim.api.nvim_echo({ { (tostring(err):gsub('^.-(E%d+:)', '%1')), 'ErrorMsg' } }, true, {}) end
    heading = { win = win, buf = buf, view = vim.fn.winsaveview() }
  end
end
map('n', '<C-d>', centered '<C-d>zz', { desc = 'Half page down' })
map('n', '<C-u>', centered '<C-u>zz', { desc = 'Half page up' })
map('n', 'n', centered 'nzzzv', { desc = 'Next match' })
map('n', 'N', centered 'Nzzzv', { desc = 'Previous match' })
map('n', 'J', 'mzJ`z', { desc = 'Join lines, keep cursor' })

-- Visual mode: keep the selection when indenting, move lines with J/K
map('x', '<', '<gv')
map('x', '>', '>gv')
map('x', 'J', ":m '>+1<CR>gv=gv", { desc = 'Move selection down', silent = true })
map('x', 'K', ":m '<-2<CR>gv=gv", { desc = 'Move selection up', silent = true })
map('x', 'y', 'y`]', { desc = 'Yank and move cursor to end of selection' })
keys.top('p', [["_dP]], 'Paste without overwriting register', { mode = 'x' })

-- Search pattern for the word under the cursor (whole word) or, in visual mode, the selected text (literal). nil if there is none.
local function target_pattern()
  if not vim.fn.mode():match '[vV\22]' then
    local word = vim.fn.expand '<cword>'
    if word == '' then
      vim.notify('No word under cursor', vim.log.levels.WARN)
      return nil
    end
    if vim.fn.match(word, [[^\k\+$]]) >= 0 then return [[\<]] .. word .. [[\>]] end
    return [[\V]] .. vim.fn.escape(word, [[/\]])
  end
  local lines = vim.fn.getregion(vim.fn.getpos 'v', vim.fn.getpos '.', { type = vim.fn.mode() })
  lines = vim.tbl_map(function(line) return (vim.fn.escape(line, [[/\]]):gsub('\t', [[\t]])) end, lines)
  return [[\V]] .. table.concat(lines, [[\n]])
end

-- Change all: open `:%s/<target>/▌/gI` with the cursor on the replacement (live preview; I = match case despite 'ignorecase')
keys.map('code', 's', function()
  local pattern = target_pattern()
  if not pattern then return end
  if vim.fn.mode() ~= 'n' then vim.api.nvim_feedkeys(vim.keycode '<Esc>', 'n', false) end
  vim.api.nvim_feedkeys(':%s/' .. pattern .. '//gI', 'n', true)
  vim.api.nvim_feedkeys(vim.keycode '<Left><Left><Left>', 'n', false)
end, 'Substitute in file', { mode = { 'n', 'x' } })

-- Change one by one: type the new text, <Esc>, then `.` changes the next match and `n` skips it (`cgn` without searching first)
keys.map('code', 'n', function()
  local pattern = target_pattern()
  if not pattern then return end
  if vim.fn.mode() ~= 'n' then vim.api.nvim_feedkeys(vim.keycode '<Esc>', 'n', false) end
  vim.fn.setreg('/', [[\C]] .. pattern)
  vim.v.searchforward = 1
  vim.o.hlsearch = true
  vim.api.nvim_feedkeys('cgn', 'n', false)
end, 'Change, then . for next', { mode = { 'n', 'x' } })

-- Delete every whole-word occurrence of the word under the cursor in the buffer
keys.map('code', 'x', function()
  local word = vim.fn.expand '<cword>'
  if word == '' then return end
  local view = vim.fn.winsaveview()
  vim.cmd(('keeppatterns %%s/\\<%s\\>//ge'):format(vim.fn.escape(word, [[/\\]])))
  vim.fn.winrestview(view)
end, 'Delete word under cursor everywhere')

-- On `op.a`: strip the `op.` prefix from every whole `op.a` in the buffer (leaves `op.b` alone)
keys.map('code', 'X', function()
  local saved = vim.bo.iskeyword
  vim.opt_local.iskeyword:append '.'
  local word = vim.fn.expand '<cword>'
  vim.bo.iskeyword = saved
  local prefix, rest = word:match '^(.*%.)([^.]+)$'
  if not prefix then return vim.notify('No dotted name under cursor', vim.log.levels.WARN) end
  local view = vim.fn.winsaveview()
  local esc = function(str) return vim.fn.escape(str, [[/\]]) end
  vim.cmd(('keeppatterns %%s/\\V\\<%s\\ze%s\\>//ge'):format(esc(prefix), esc(rest)))
  vim.fn.winrestview(view)
end, 'Strip prefix of dotted name everywhere')

-- Windows
-- <C-hjkl> focus maps live in plugins/navigation.lua (vim-tmux-navigator)
keys.map('window', 'v', '<C-w>v', 'Split vertical')
keys.map('window', 's', '<C-w>s', 'Split horizontal')
keys.map('window', 'c', '<C-w>c', 'Close window')
keys.map('window', 'o', '<C-w>o', 'Close other windows')
keys.map('window', '=', '<C-w>=', 'Equalize windows')

-- Buffers
map('n', '<S-h>', '<cmd>bprevious<CR>', { desc = 'Previous buffer' })
map('n', '<S-l>', '<cmd>bnext<CR>', { desc = 'Next buffer' })
keys.map('buffer', 'd', function() require('mini.bufremove').delete() end, 'Delete buffer')
keys.map('buffer', 'o', function()
  local cur = vim.api.nvim_get_current_buf()
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if b ~= cur and vim.bo[b].buflisted and not vim.bo[b].modified then require('mini.bufremove').delete(b) end
  end
end, 'Delete other buffers')

-- Tabs
keys.map('tab', 'n', '<cmd>tabnew<CR>', 'New tab')
keys.map('tab', 'd', '<cmd>tabclose<CR>', 'Close tab')
keys.map('tab', 'o', '<cmd>tabonly<CR>', 'Close other tabs')
keys.map('tab', ']', '<cmd>tabnext<CR>', 'Next tab')
keys.map('tab', '[', '<cmd>tabprevious<CR>', 'Previous tab')

-- Diagnostics (lists live under <leader>x in plugins/navigation.lua)
keys.map('diag', 'd', vim.diagnostic.open_float, 'Line diagnostics', { shortcut = 'D' })

-- Toggles
keys.map('toggle', 'd', function() vim.diagnostic.enable(not vim.diagnostic.is_enabled { bufnr = 0 }, { bufnr = 0 }) end, 'Diagnostics (buffer)')
keys.map('toggle', 'r', function() vim.wo.relativenumber = not vim.wo.relativenumber end, 'Relative number')
keys.map('toggle', 'l', function() vim.wo.wrap = not vim.wo.wrap end, 'Line wrap')
keys.map('toggle', 's', function() vim.wo.spell = not vim.wo.spell end, 'Spell')
keys.map('toggle', 'u', function()
  vim.cmd.packadd 'nvim.undotree'
  require('undotree').open { command = 'topleft 40vnew' }
end, 'Undo tree')

-- :ReloadConfig re-runs the parts of the config that are safe to re-run (diagnostics, keymaps, autocmds).
-- Options (ui2 hook) and plugins (vim.pack) are not idempotent: use :restart for those.
vim.api.nvim_create_user_command('ReloadConfig', function()
  for _, name in ipairs { 'config.diagnostics', 'config.keys', 'config.keymaps', 'config.autocmds' } do
    package.loaded[name] = nil
    local ok, err = pcall(require, name)
    if not ok then return vim.notify('Reload failed in ' .. name .. ':\n' .. err, vim.log.levels.ERROR) end
  end
  vim.notify 'Config reloaded (diagnostics, keymaps, autocmds)'
end, { desc = 'Reload keymaps, autocmds and diagnostics' })
