-- Global keymaps. Plugin-specific maps live next to their plugin in lua/plugins.
local map = vim.keymap.set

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
map('x', '<leader>p', [["_dP]], { desc = '[P]aste without overwriting register' })

-- Windows
map('n', '<C-h>', '<C-w>h', { desc = 'Focus left window' })
map('n', '<C-j>', '<C-w>j', { desc = 'Focus lower window' })
map('n', '<C-k>', '<C-w>k', { desc = 'Focus upper window' })
map('n', '<C-l>', '<C-w>l', { desc = 'Focus right window' })
map('n', '<leader>wv', '<C-w>v', { desc = 'Split [v]ertical' })
map('n', '<leader>ws', '<C-w>s', { desc = 'Split horizontal' })
map('n', '<leader>wc', '<C-w>c', { desc = '[C]lose window' })
map('n', '<leader>wo', '<C-w>o', { desc = 'Close [o]ther windows' })
map('n', '<leader>w=', '<C-w>=', { desc = 'Equalize windows' })

-- Buffers
map('n', '<S-h>', '<cmd>bprevious<CR>', { desc = 'Previous buffer' })
map('n', '<S-l>', '<cmd>bnext<CR>', { desc = 'Next buffer' })
map('n', '<leader>bd', function() require('mini.bufremove').delete() end, { desc = '[B]uffer [D]elete' })
map('n', '<leader>bo', function()
  local cur = vim.api.nvim_get_current_buf()
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if b ~= cur and vim.bo[b].buflisted and not vim.bo[b].modified then require('mini.bufremove').delete(b) end
  end
end, { desc = '[B]uffer delete [O]thers' })

-- Tabs
map('n', '<leader><Tab>n', '<cmd>tabnew<CR>', { desc = '[N]ew tab' })
map('n', '<leader><Tab>d', '<cmd>tabclose<CR>', { desc = '[D]elete tab' })
map('n', '<leader><Tab>o', '<cmd>tabonly<CR>', { desc = 'Close [o]ther tabs' })
map('n', '<leader><Tab>]', '<cmd>tabnext<CR>', { desc = 'Next tab' })
map('n', '<leader><Tab>[', '<cmd>tabprevious<CR>', { desc = 'Previous tab' })

-- Diagnostics
map('n', '<leader>q', vim.diagnostic.setloclist, { desc = 'Diagnostics in loclist' })
map('n', '<leader>cd', vim.diagnostic.open_float, { desc = '[C]ode: line [d]iagnostics' })
map(
  'n',
  '<leader>td',
  function() vim.diagnostic.enable(not vim.diagnostic.is_enabled { bufnr = 0 }, { bufnr = 0 }) end,
  { desc = '[T]oggle [D]iagnostics (buffer)' }
)

-- Toggles
map('n', '<leader>tr', function() vim.wo.relativenumber = not vim.wo.relativenumber end, { desc = '[T]oggle [R]elative number' })
map('n', '<leader>tl', function() vim.wo.wrap = not vim.wo.wrap end, { desc = '[T]oggle line wrap' })
map('n', '<leader>ts', function() vim.wo.spell = not vim.wo.spell end, { desc = '[T]oggle [S]pell' })

map('n', '<leader>tu', function()
  vim.cmd.packadd 'nvim.undotree'
  require('undotree').open { command = 'topleft 40vnew' }
end, { desc = '[T]oggle [U]ndo tree' })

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
