local gh = require('config.util').gh

vim.pack.add { gh 'lewis6991/gitsigns.nvim', gh 'tpope/vim-fugitive' }

require('gitsigns').setup {
  signs = {
    add = { text = '+' },
    change = { text = '~' },
    delete = { text = '_' },
    topdelete = { text = '‾' },
    changedelete = { text = '~' },
  },
  on_attach = function(bufnr)
    local gs = require 'gitsigns'
    local function map(mode, lhs, rhs, desc) vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc }) end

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
    map('n', '<leader>hs', gs.stage_hunk, '[S]tage hunk')
    map('n', '<leader>hr', gs.reset_hunk, '[R]eset hunk')
    map('v', '<leader>hs', function() gs.stage_hunk { vim.fn.line '.', vim.fn.line 'v' } end, '[S]tage hunk')
    map('v', '<leader>hr', function() gs.reset_hunk { vim.fn.line '.', vim.fn.line 'v' } end, '[R]eset hunk')
    map('n', '<leader>hS', gs.stage_buffer, '[S]tage buffer')
    map('n', '<leader>hR', gs.reset_buffer, '[R]eset buffer')
    map('n', '<leader>hp', gs.preview_hunk, '[P]review hunk')
    map('n', '<leader>hi', gs.preview_hunk_inline, 'Preview hunk [i]nline')
    map('n', '<leader>hb', function() gs.blame_line { full = true } end, '[B]lame line')
    map('n', '<leader>hd', gs.diffthis, '[D]iff against index')
    map('n', '<leader>hD', function() gs.diffthis '@' end, '[D]iff against last commit')
    map('n', '<leader>hq', gs.setqflist, 'Hunks in this file to quickfix')
    map('n', '<leader>hQ', function() gs.setqflist 'all' end, 'Hunks in repo to quickfix')

    -- Toggles and text object
    map('n', '<leader>tb', gs.toggle_current_line_blame, '[T]oggle git [b]lame line')
    map('n', '<leader>tw', gs.toggle_word_diff, '[T]oggle git [w]ord diff')
    map({ 'o', 'x' }, 'ih', gs.select_hunk, 'Select hunk')
  end,
}

-- Fugitive
vim.keymap.set('n', '<leader>gs', '<cmd>Git<CR>', { desc = '[G]it [S]tatus' })
vim.keymap.set('n', '<leader>gb', '<cmd>Git blame<CR>', { desc = '[G]it [B]lame (file)' })
vim.keymap.set('n', '<leader>gd', '<cmd>Gdiffsplit<CR>', { desc = '[G]it [D]iff split' })
vim.keymap.set('n', '<leader>gl', '<cmd>Git log --oneline<CR>', { desc = '[G]it [L]og' })

-- Diffview: review a branch, resolve conflicts, browse file history
vim.pack.add { gh 'sindrets/diffview.nvim' }
require('diffview').setup {}
vim.keymap.set('n', '<leader>gv', '<cmd>DiffviewOpen<CR>', { desc = '[G]it Diff[v]iew' })
vim.keymap.set('n', '<leader>gq', '<cmd>DiffviewClose<CR>', { desc = '[G]it Diffview [q]uit' })
vim.keymap.set('n', '<leader>gf', '<cmd>DiffviewFileHistory %<CR>', { desc = '[G]it [f]ile history' })
vim.keymap.set('n', '<leader>gF', '<cmd>DiffviewFileHistory<CR>', { desc = '[G]it repo history' })
