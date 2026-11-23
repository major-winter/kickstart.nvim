-- Global keymaps. Plugin-specific maps live next to their plugin in lua/plugins.
-- <leader> maps go through config.keys (groups + top-level whitelist); the rest use vim.keymap.set.
local map = vim.keymap.set
local keys = require 'config.keys'

-- Basics
map('n', '<Esc>', '<cmd>nohlsearch<CR>', { desc = 'Clear search highlight' })
map({ 'n', 'i', 'x' }, '<C-s>', '<cmd>write<CR><Esc>', { desc = 'Save file' })
map('n', 'Q', '<Nop>') -- no Ex mode
map('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

-- Wrapped lines: move by screen line unless a count is given
map({ 'n', 'x' }, 'j', "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })
map({ 'n', 'x' }, 'k', "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })

-- Keep the cursor centered while scrolling/searching
map('n', '<C-d>', '<C-d>zz')
map('n', '<C-u>', '<C-u>zz')
map('n', 'n', 'nzzzv')
map('n', 'N', 'Nzzzv')
map('n', 'J', 'mzJ`z', { desc = 'Join lines, keep cursor' })

-- Visual mode: keep the selection when indenting, move lines with J/K
map('x', '<', '<gv')
map('x', '>', '>gv')
map('x', 'J', ":m '>+1<CR>gv=gv", { desc = 'Move selection down', silent = true })
map('x', 'K', ":m '<-2<CR>gv=gv", { desc = 'Move selection up', silent = true })
map('x', 'y', 'y`]', { desc = 'Yank and move cursor to end of selection' })
keys.top('p', [["_dP]], 'Paste without overwriting register', { mode = 'x' })

-- Windows
map('n', '<C-h>', '<C-w>h', { desc = 'Focus left window' })
map('n', '<C-j>', '<C-w>j', { desc = 'Focus lower window' })
map('n', '<C-k>', '<C-w>k', { desc = 'Focus upper window' })
map('n', '<C-l>', '<C-w>l', { desc = 'Focus right window' })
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
keys.map('diag', 'd', vim.diagnostic.open_float, 'Line diagnostics')

-- Toggles
keys.map('toggle', 'd', function() vim.diagnostic.enable(not vim.diagnostic.is_enabled { bufnr = 0 }, { bufnr = 0 }) end, 'Diagnostics (buffer)')
keys.map('toggle', 'r', function() vim.wo.relativenumber = not vim.wo.relativenumber end, 'Relative number')
keys.map('toggle', 'l', function() vim.wo.wrap = not vim.wo.wrap end, 'Line wrap')
keys.map('toggle', 's', function() vim.wo.spell = not vim.wo.spell end, 'Spell')
keys.map('toggle', 'u', function()
  vim.cmd.packadd 'nvim.undotree'
  require('undotree').open { command = 'topleft 40vnew' }
end, 'Undo tree')

-- Custom tabline: "1:file 2:file"
function _G.MyTabLine()
  local s = ''
  for i = 1, vim.fn.tabpagenr '$' do
    local buf = vim.fn.tabpagebuflist(i)[vim.fn.tabpagewinnr(i)]
    local name = vim.fn.bufname(buf)
    name = name ~= '' and vim.fn.fnamemodify(name, ':t') or '[No Name]'
    s = s .. (i == vim.fn.tabpagenr() and '%#TabLineSel#' or '%#TabLine#') .. ' ' .. i .. ':' .. name .. ' '
  end
  return s .. '%#TabLineFill#'
end
vim.o.tabline = '%!v:lua.MyTabLine()'
