local o = vim.o

-- UI
o.termguicolors = true
o.number = true
o.relativenumber = true
o.cursorline = true
o.guicursor = 'n-v-c:block-Cursor/lCursor-blinkon500-blinkoff300,i-ci-ve:ver25-Cursor/lCursor-blinkon500-blinkoff300,r-cr-o:hor20-Cursor/lCursor'
o.signcolumn = 'yes'
o.showmode = false -- statusline already shows it
o.laststatus = 3 -- one global statusline
o.scrolloff = 10
o.pumheight = 12
o.winborder = 'rounded'
o.list = true
vim.opt.fillchars = { eob = ' ' } -- no ~ after the last line
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }
vim.opt.shortmess:append 'cI' -- no intro screen, no completion messages

-- Messages: experimental ui2 floats vim.notify/echo in a "msg" window (no-op without a UI, e.g. headless)
local ui2 = require 'vim._core.ui2'
ui2.enable { msg = { targets = { default = 'msg' } } }

-- ui2 hardcodes the msg window to the bottom-right; re-anchor it to the top-right after every reposition.
if ui2.msg then
  local set_pos = ui2.msg.set_pos
  ui2.msg.set_pos = function(tgt, ...)
    set_pos(tgt, ...)
    local win = ui2.wins.msg
    if (tgt == nil or tgt == 'msg') and win and vim.api.nvim_win_is_valid(win) then
      pcall(vim.api.nvim_win_set_config, win, {
        relative = 'editor',
        anchor = 'NE',
        row = vim.o.showtabline > 0 and 1 or 0, -- stay below the bufferline
        col = vim.o.columns,
      })
    end
  end
end

-- Editing
o.mouse = 'a'
o.breakindent = true
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.virtualedit = 'block'
o.confirm = true -- ask instead of failing on unsaved changes
o.spelllang = 'en,de'
o.jumpoptions = 'stack,view' -- <C-o>/<C-i> also restore the scroll position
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
o.foldtext = '' -- show the folded line with its syntax colours
