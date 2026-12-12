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
        -- Selection: bright purple, so it can't be confused with CursorLine (gruvbox's default Visual is the same bg2 grey).
        -- Dark fg on top: syntax colours (grey comments especially) are unreadable on this light bg.
        Visual = { fg = '#1d2021', bg = '#d3869b' },
        VisualNOS = { fg = '#1d2021', bg = '#d3869b' },
        -- Explicit fg/bg so the character under the block cursor stays readable
        Cursor = { fg = '#1d2021', bg = '#fabd2f', reverse = false },
        lCursor = { fg = '#1d2021', bg = '#fabd2f', reverse = false },
        TermCursor = { fg = '#1d2021', bg = '#fabd2f', reverse = false },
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

-- Statusline ------------------------------------------------------------------
-- Design: quiet by default, colour only where it carries meaning.
--   ▌NOR  lua/plugins/ui.lua +  @q  [2/7]        ✖1 ⚠2   main +2 ~1   lua   128:14/340 ▆
-- * One soft bar (gruvbox bg0_s) instead of blocks, so it doesn't fight the tmux bar below.
-- * The mode is a thin coloured edge + short name; the only loud element.
-- * Path: directory dimmed, file name bright — the eye lands on the file.
-- * Shown only when it matters: unsaved (+), macro recording (@q), search match [n/m],
--   visual selection size, diagnostics, git changes.
-- * Right edge: line:col/total and a one-character scrollbar.
local nerd = vim.g.have_nerd_font
local palette = {
    bar = '#32302f',
    text = '#ebdbb2',
    dim = '#928374',
    faint = '#665c54',
    normal = '#83a598',
    insert = '#b8bb26',
    visual = '#d3869b',
    replace = '#fb4934',
    command = '#fabd2f',
    terminal = '#8ec07c',
    added = '#b8bb26',
    changed = '#fe8019',
    removed = '#fb4934',
    error = '#fb4934',
    warn = '#fabd2f',
    info = '#83a598',
    hint = '#8ec07c',
    modified = '#fe8019',
    recording = '#fb4934',
    search = '#fabd2f',
}
local glyph = {
    edge = '▌',
    branch = nerd and '\u{e0a0} ' or '',
    readonly = nerd and '\u{f023}' or 'RO',
    diag = nerd and { '\u{f057} ', '\u{f071} ', '\u{f05a} ', '\u{f0eb} ' } or { 'E', 'W', 'I', 'H' },
    scroll = { '▁', '▂', '▃', '▄', '▅', '▆', '▇', '█' },
}
local modes = {
    n = { 'NOR', 'normal' },
    v = { 'VIS', 'visual' },
    V = { 'V·L', 'visual' },
    ['\22'] = { 'V·B', 'visual' },
    s = { 'SEL', 'visual' },
    S = { 'S·L', 'visual' },
    ['\19'] = { 'S·B', 'visual' },
    i = { 'INS', 'insert' },
    R = { 'REP', 'replace' },
    c = { 'CMD', 'command' },
    r = { 'ASK', 'command' },
    ['!'] = { 'SH', 'terminal' },
    t = { 'TER', 'terminal' },
}

local function set_statusline_highlights()
    local function hl(name, fg, extra) vim.api.nvim_set_hl(0, name, vim.tbl_extend('force', { fg = fg, bg = palette.bar }, extra or {})) end
    hl('StatusLine', palette.text)
    hl('StatusLineNC', palette.dim)
    hl('StlText', palette.text)
    hl('StlFile', palette.text, { bold = true })
    hl('StlDim', palette.dim)
    hl('StlFaint', palette.faint)
    for _, kind in ipairs { 'normal', 'insert', 'visual', 'replace', 'command', 'terminal' } do
        hl('StlMode_' .. kind, palette[kind], { bold = true })
    end
    for _, kind in ipairs { 'added', 'changed', 'removed', 'error', 'warn', 'info', 'hint', 'modified', 'search' } do
        hl('Stl_' .. kind, palette[kind])
    end
    hl('Stl_recording', palette.recording, { bold = true })
end
set_statusline_highlights()

local statusline_group = vim.api.nvim_create_augroup('user-statusline', { clear = true })
vim.api.nvim_create_autocmd('ColorScheme', { group = statusline_group, desc = 'Re-apply statusline colours', callback = set_statusline_highlights })
vim.api.nvim_create_autocmd({ 'RecordingEnter', 'RecordingLeave' }, {
    group = statusline_group,
    desc = 'Show/hide the @register macro indicator',
    callback = function()
        vim.schedule(function() vim.cmd.redrawstatus() end)
    end,
})

local function escape(text) return (text:gsub('%%', '%%%%')) end
local function join(parts)
    return table.concat(vim.tbl_filter(function(part) return part ~= '' end, parts), '  ')
end

local function file_part(wide)
    if vim.bo.buftype ~= '' and vim.bo.buftype ~= 'acwrite' then return '%#StlDim#' .. escape(vim.bo.filetype ~= '' and vim.bo.filetype or vim.bo.buftype) end
    local name = vim.fn.expand '%:t'
    if name == '' then return '%#StlDim#[scratch]' end
    local directory = vim.fn.expand '%:~:.:h'
    directory = directory == '.' and '' or ((wide and directory or vim.fn.pathshorten(directory)) .. '/')
    local text = '%#StlDim#' .. escape(directory) .. '%#StlFile#' .. escape(name)
    if vim.bo.modified then text = text .. ' %#Stl_modified#+' end
    if vim.bo.readonly or not vim.bo.modifiable then text = text .. ' %#StlDim#' .. glyph.readonly end
    return text
end

local function recording_part()
    local register = vim.fn.reg_recording()
    return register ~= '' and ('%#Stl_recording#@' .. register) or ''
end

local function search_part()
    if vim.v.hlsearch == 0 then return '' end
    local ok, count = pcall(vim.fn.searchcount, { maxcount = 999, timeout = 30 })
    if not ok or not count.total or count.total == 0 then return '' end
    local total = count.incomplete == 2 and '999+' or tostring(count.total)
    return '%#Stl_search#[' .. count.current .. '/' .. total .. ']'
end

local function selection_part(mode_key)
    if not mode_key:match '[vV\22]' then return '' end
    local lines = math.abs(vim.fn.line 'v' - vim.fn.line '.') + 1
    if mode_key == 'v' and lines == 1 then return '%#StlText#' .. (vim.fn.wordcount().visual_chars or 0) .. ' chars' end
    if mode_key == '\22' then return '%#StlText#' .. lines .. '×' .. (math.abs(vim.fn.virtcol 'v' - vim.fn.virtcol '.') + 1) end
    return '%#StlText#' .. lines .. ' lines'
end

local function diagnostics_part()
    local counts, parts = vim.diagnostic.count(0), {}
    for severity, kind in ipairs { 'error', 'warn', 'info', 'hint' } do
        if (counts[severity] or 0) > 0 then table.insert(parts, '%#Stl_' .. kind .. '#' .. glyph.diag[severity] .. counts[severity]) end
    end
    return table.concat(parts, ' ')
end

local function git_part()
    local branch = vim.b.gitsigns_head
    if not branch or branch == '' then return '' end
    local parts, status = { '%#StlDim#' .. glyph.branch .. escape(branch) }, vim.b.gitsigns_status_dict or {}
    for _, change in ipairs { { 'added', '+' }, { 'changed', '~' }, { 'removed', '-' } } do
        if (status[change[1]] or 0) > 0 then table.insert(parts, '%#Stl_' .. change[1] .. '#' .. change[2] .. status[change[1]]) end
    end
    return table.concat(parts, ' ')
end

local function filetype_part()
    local filetype = vim.bo.filetype
    if filetype == '' or vim.bo.buftype ~= '' then return '' end
    local icon = (nerd and MiniIcons) and (MiniIcons.get('filetype', filetype) .. ' ') or ''
    return '%#StlDim#' .. icon .. filetype
end

local function position_part(mode_hl)
    local current, total = vim.fn.line '.', vim.fn.line '$'
    local bar = glyph.scroll[math.min(#glyph.scroll, math.floor((current - 1) / math.max(total, 1) * #glyph.scroll) + 1)]
    return '%#StlText#%l%#StlFaint#:%#StlText#%v%#StlFaint#/%L ' .. mode_hl .. bar
end

local statusline = require 'mini.statusline'
statusline.setup {
    use_icons = nerd,
    content = {
        active = function()
            local mode_key = vim.fn.mode():sub(1, 1)
            local mode = modes[mode_key] or modes.n
            local mode_hl = '%#StlMode_' .. mode[2] .. '#'
            local wide = vim.o.columns >= 110
            local left = join { mode_hl .. glyph.edge .. mode[1], file_part(wide), recording_part(), search_part(), selection_part(mode_key) }
            local right = join { diagnostics_part(), wide and git_part() or '', wide and filetype_part() or '', position_part(mode_hl) }
            return left .. '%#StatusLine#%<%=' .. right .. ' '
        end,
    },
}
