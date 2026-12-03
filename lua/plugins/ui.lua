local gh = require('config.util').gh

vim.pack.add {
  gh 'ellisonleao/gruvbox.nvim',
  gh 'folke/which-key.nvim',
  gh 'folke/todo-comments.nvim',
  gh 'lukas-reineke/indent-blankline.nvim',
  gh 'NMAC427/guess-indent.nvim',
  gh 'nvim-mini/mini.nvim',
}

-- Colorscheme
require('gruvbox').setup {
  contrast = 'hard',
  italic = { comments = true },
  overrides = {
    CursorLine = { bg = '#665c54' }, -- bg2: easier to see than the default bg1
    CursorLineNr = { fg = '#fabd2f', bg = '#665c54', bold = true },
    -- Explicit fg/bg so the character under the block cursor stays readable
    Cursor = { fg = '#1d2021', bg = '#d65d0e', reverse = false },
    lCursor = { fg = '#1d2021', bg = '#d65d0e', reverse = false },
    TermCursor = { fg = '#1d2021', bg = '#d65d0e', reverse = false },
    -- which-key popup: lighter solid panel so it stands out from the buffer
    WhichKeyNormal = { bg = '#665c54' },
    WhichKeyBorder = { fg = '#fabd2f', bg = '#665c54' },
    -- fidget notification dialog: vivid blue background with a yellow frame
    FidgetNormal = { fg = '#ebdbb2', bg = '#076678' },
    FidgetBorder = { fg = '#fabd2f', bg = '#076678' },
    FidgetTitle = { fg = '#fabd2f', bg = '#076678', bold = true },
    FidgetTask = { fg = '#ebdbb2', bg = '#076678' },
    -- bold text; explicit fg (same colors the gruvbox links resolve to) so bold doesn't drop them
    WhichKey = { fg = '#b8bb26', bg = '#665c54', bold = true },
    WhichKeyGroup = { fg = '#fb4934', bg = '#665c54', bold = true },
    WhichKeyDesc = { fg = '#ebdbb2', bg = '#665c54', bold = true },
    WhichKeySeparator = { fg = '#bdae93', bg = '#665c54', bold = true },
    WhichKeyValue = { fg = '#bdae93', bg = '#665c54', bold = true },
    -- group bullets: one color per group (see keys.lua)
    WhichKeyIconAzure = { fg = '#83a598', bg = '#665c54' },
    WhichKeyIconOrange = { fg = '#fe8019', bg = '#665c54' },
    WhichKeyIconYellow = { fg = '#fabd2f', bg = '#665c54' },
    WhichKeyIconGreen = { fg = '#b8bb26', bg = '#665c54' },
    WhichKeyIconRed = { fg = '#fb4934', bg = '#665c54' },
    WhichKeyIconPurple = { fg = '#d3869b', bg = '#665c54' },
    WhichKeyIconCyan = { fg = '#8ec07c', bg = '#665c54' },
    WhichKeyIconGrey = { fg = '#bdae93', bg = '#665c54' },
    WhichKeyIcon = { fg = '#bdae93', bg = '#665c54' },
    WhichKeyTitle = { fg = '#fabd2f', bg = '#665c54', bold = true },
  },
}
vim.o.background = 'dark'
vim.cmd.colorscheme 'gruvbox'

-- Show pending keybinds
-- Cluster groups by bullet color (cool -> warm) so same-colored groups sit next to each other
local color_rank = {}
for i, c in ipairs { 'Azure', 'Cyan', 'Green', 'Yellow', 'Orange', 'Red', 'Purple' } do
  color_rank['WhichKeyIcon' .. c] = i
end

require('which-key').setup {
  delay = 0,
  sort = { 'local', 'order', 'group', function(item) return color_rank[item.icon_hl] or 99 end, 'alphanum', 'mod' },
  win = {
    row = 0.5, -- centered (fractions of the free space); the popup may cover the cursor
    col = 0.5,
    no_overlap = false,
    width = { min = 60, max = 100 }, -- fit the content instead of spanning the screen
    border = 'rounded', -- ╭─╮ rounded corners
    padding = { 1, 2 }, -- 1 row ≈ 2 columns on screen, so the margin looks even on all sides
  },
  icons = { mappings = true, rules = false }, -- mappings: only the colored group bullets from keys.lua (rules = false: no nerd-font glyphs)
  spec = vim.list_extend(require('config.keys').which_key_spec(), {
    { 'gr', group = 'LSP actions' },
    { 'gt', group = 'Go to' },
    -- Rarely used: still mapped (navigation.lua), just not listed in the popup
    { '<leader>1', hidden = true },
    { '<leader>2', hidden = true },
    { '<leader>3', hidden = true },
    { '<leader>4', hidden = true },
  }),
}

require('config.keys').top('?', function() require('which-key').show { global = false } end, 'Buffer-local keymaps')

require('guess-indent').setup {}
require('ibl').setup {}
-- Scope-start line: a terminal can't draw a thick underline, so mark it with a bold, vivid blue background instead
local scope_bg = '#076678'
local function scope_start()
  vim.api.nvim_set_hl(0, '@ibl.scope.underline.1', { bg = scope_bg, bold = true })
  vim.api.nvim_set_hl(0, 'UserScopeCap', { fg = scope_bg }) -- caps: same color as the marker, no background
end
scope_start()
vim.api.nvim_create_autocmd(
  'ColorScheme',
  { group = vim.api.nvim_create_augroup('user-ibl-underline', { clear = true }), desc = 'Reapply scope-start style', callback = scope_start }
)

-- Round the marker: a terminal can't round a background, so add half-circle caps (Nerd Font) at both ends of ibl's scope-start highlight
if vim.g.have_nerd_font then
  local cap_ns = vim.api.nvim_create_namespace 'user-scope-caps'
  local function draw_caps(buf)
    if not vim.api.nvim_buf_is_valid(buf) then return end
    vim.api.nvim_buf_clear_namespace(buf, cap_ns, 0, -1)
    local ibl_ns = vim.api.nvim_get_namespaces()['indent_blankline']
    if not ibl_ns then return end
    for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(buf, ibl_ns, 0, -1, { details = true })) do
      local row, col, d = mark[2], mark[3], mark[4]
      if d.hl_group == '@ibl.scope.underline.1' and d.end_col then
        vim.api.nvim_buf_set_extmark(buf, cap_ns, row, d.end_col, { virt_text = { { '\u{e0b4}', 'UserScopeCap' } }, virt_text_pos = 'inline' })
        if col > 0 then
          vim.api.nvim_buf_set_extmark(buf, cap_ns, row, col - 1, { virt_text = { { '\u{e0b6}', 'UserScopeCap' } }, virt_text_pos = 'overlay' })
        else
          vim.api.nvim_buf_set_extmark(buf, cap_ns, row, 0, { virt_text = { { '\u{e0b6}', 'UserScopeCap' } }, virt_text_pos = 'inline' })
        end
      end
    end
  end
  vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI', 'BufEnter', 'TextChanged' }, {
    group = vim.api.nvim_create_augroup('user-scope-caps', { clear = true }),
    desc = 'Draw rounded caps on the scope-start marker',
    callback = function(ev)
      vim.defer_fn(function() draw_caps(ev.buf) end, 30)
    end, -- after ibl has redrawn
  })
end
require('todo-comments').setup { signs = false }
vim.keymap.set('n', ']t', function() require('todo-comments').jump_next() end, { desc = 'Next todo comment' })
vim.keymap.set('n', '[t', function() require('todo-comments').jump_prev() end, { desc = 'Previous todo comment' })

-- mini.nvim modules
if vim.g.have_nerd_font then
  require('mini.icons').setup()
  MiniIcons.mock_nvim_web_devicons() -- for plugins that expect nvim-web-devicons
end

-- Around/inside textobjects. `aa`/`ii` avoid clashing with built-in incremental selection
require('mini.ai').setup { n_lines = 500, mappings = { around_next = 'aa', inside_next = 'ii' } }
-- sa{motion}{char}, sd{char}, sr{old}{new}
require('mini.surround').setup()
require('mini.bufremove').setup()

local statusline = require 'mini.statusline'
statusline.setup { use_icons = vim.g.have_nerd_font }
---@diagnostic disable-next-line: duplicate-set-field
statusline.section_location = function() return '%2l:%-2v' end
