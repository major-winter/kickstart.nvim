local o = vim.o

-- UI
o.termguicolors = true
o.number = true
o.relativenumber = true
o.cursorline = true
o.guicursor = 'n-v-c:block-Cursor/lCursor-blinkon500-blinkoff300,i-ci-ve:ver25-Cursor/lCursor-blinkon500-blinkoff300,r-cr-o:hor20-Cursor/lCursor'
o.signcolumn = 'yes:2'
o.showmode = false -- statusline already shows it
o.laststatus = 3 -- one global statusline
o.scrolloff = 10
o.pumheight = 12
o.winborder = 'rounded'
o.list = true
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }
vim.opt.shortmess:append 'cI' -- no intro screen, no completion messages

-- Editing
o.mouse = 'a'
o.breakindent = true
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.smartindent = true
o.virtualedit = 'block'
o.confirm = true -- ask instead of failing on unsaved changes
vim.schedule(function() o.clipboard = 'unnamedplus' end) -- scheduled: it slows startup

-- Search
o.ignorecase = true
o.smartcase = true
o.inccommand = 'split'
o.grepprg = 'rg --vimgrep --smart-case'
o.grepformat = '%f:%l:%c:%m'

-- Windows
o.splitright = true
o.splitbelow = true
o.splitkeep = 'screen'

-- Files & timing
o.exrc = true -- trust-prompted per-project .nvim.lua
o.sessionoptions = 'buffers,curdir,tabpages,winsize,help,globals,skiprtp,folds'
o.undofile = true
o.updatetime = 250
o.timeoutlen = 300

-- Folds: open by default, driven by treesitter once a parser attaches
o.foldlevelstart = 99
