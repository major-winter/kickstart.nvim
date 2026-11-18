local function augroup(name) return vim.api.nvim_create_augroup('user-' .. name, { clear = true }) end
local autocmd = vim.api.nvim_create_autocmd

autocmd('TextYankPost', {
  group = augroup 'yank',
  desc = 'Highlight yanked text',
  callback = function() vim.hl.on_yank() end,
})

autocmd('BufReadPost', {
  group = augroup 'last-position',
  desc = 'Restore last cursor position',
  callback = function(ev)
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then pcall(vim.api.nvim_win_set_cursor, 0, mark) end
  end,
})

autocmd('VimResized', {
  group = augroup 'resize',
  desc = 'Equalize splits when the terminal is resized',
  command = 'tabdo wincmd =',
})

autocmd({ 'FocusGained', 'BufEnter' }, {
  group = augroup 'checktime',
  desc = 'Reload files changed outside Neovim',
  command = 'silent! checktime',
})

autocmd('BufWritePre', {
  group = augroup 'mkdir',
  desc = 'Create missing parent directories on save',
  callback = function(ev)
    if ev.match:match '^%w%w+:[\\/][\\/]' then return end
    vim.fn.mkdir(vim.fn.fnamemodify(vim.uv.fs_realpath(ev.match) or ev.match, ':p:h'), 'p')
  end,
})

autocmd('FileType', {
  group = augroup 'close-with-q',
  desc = 'Close helper windows with q',
  pattern = { 'help', 'qf', 'man', 'checkhealth', 'fugitive', 'notify' },
  callback = function(ev) vim.keymap.set('n', 'q', '<cmd>close<CR>', { buffer = ev.buf, silent = true }) end,
})

autocmd('FileType', {
  group = augroup 'markdown',
  desc = 'Reading-friendly options for markdown',
  pattern = 'markdown',
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.list = false
    vim.opt_local.conceallevel = 2
    vim.opt_local.relativenumber = false
    vim.opt_local.signcolumn = 'no'
    vim.opt_local.spell = true
  end,
})
