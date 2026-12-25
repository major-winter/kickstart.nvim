-- Start screen (mini.starter, part of mini.nvim): shown when nvim opens without a file, or with just a directory.
-- Type to filter, j/k or arrows to move, <CR> to open. <leader> maps work here too.
local starter = require 'mini.starter'
local palette = require 'config.palette'

-- `nvim .` / `nvim some/dir`: go to that directory and start as plain `nvim`, so the dashboard shows (`\` opens the tree).
-- Must run before neo-tree's setup, which takes over a directory buffer; `:edit some/dir` later still opens the tree.
if vim.v.vim_did_enter == 0 and vim.fn.argc() == 1 and vim.fn.isdirectory(vim.fn.argv(0)) == 1 then
  local dir = vim.fn.fnamemodify(vim.fn.argv(0), ':p')
  vim.cmd '%argdelete'
  vim.cmd 'silent! 0file' -- drop the directory name from the startup buffer
  vim.cmd.cd(vim.fn.fnameescape(dir))
end

local logo = {
  '███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗',
  '████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║',
  '██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║',
  '██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║',
  '██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║',
  '╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝',
}
local gradient = { palette.yellow, palette.yellow, palette.orange, palette.orange, palette.red, palette.red }

local function set_highlights()
  local function hl(name, opts) vim.api.nvim_set_hl(0, name, opts) end
  for i, color in ipairs(gradient) do
    hl('UserLogo' .. i, { fg = color, bold = true })
  end
  hl('MiniStarterHeader', { fg = palette.dim })
  hl('MiniStarterFooter', { fg = palette.dim, italic = true })
  hl('MiniStarterSection', { fg = palette.yellow, bold = true })
  hl('MiniStarterItem', { fg = palette.text })
  hl('MiniStarterItemPrefix', { fg = palette.orange, bold = true })
  hl('MiniStarterItemBullet', { fg = palette.faint })
  hl('MiniStarterCurrent', { fg = palette.yellow, bold = true })
  hl('MiniStarterQuery', { fg = palette.green, bold = true })
end
set_highlights()
local group = vim.api.nvim_create_augroup('user-dashboard', { clear = true })
vim.api.nvim_create_autocmd('ColorScheme', { group = group, desc = 'Re-apply dashboard colours', callback = set_highlights })

-- Files pinned with harpoon in this directory (the section is absent when there are none)
local function pinned()
  local items = {}
  for _, item in ipairs(require('harpoon'):list().items) do
    if item and item.value and item.value ~= '' then
      table.insert(items, { name = item.value, action = 'edit ' .. vim.fn.fnameescape(item.value), section = 'Pinned' })
    end
  end
  return items
end

local function recent()
  local items = starter.sections.recent_files(5, true, true)()
  -- A new project has no recent files yet: leave the section out instead of showing a placeholder
  if #items == 1 and items[1].action == '' then return {} end
  for _, item in ipairs(items) do
    item.section = 'Recent files'
  end
  return items
end

local function action(name, run) return { name = name, action = run, section = 'Actions' } end

-- One highlight per logo line, for the gradient (mini.starter gives the whole header a single group)
local function color_logo(content)
  for _, line in ipairs(content) do
    for _, unit in ipairs(line) do
      for i, text in ipairs(logo) do
        if unit.type == 'header' and unit.string == text then unit.hl = 'UserLogo' .. i end
      end
    end
  end
  return content
end

starter.setup {
  silent = true, -- no "Query:" message on every keypress; the matching prefix is highlighted anyway
  query_updaters = 'abcdefghilmnopqrstuvwxyz0123456789_-.', -- no j/k: they move, see below
  header = function() return table.concat(logo, '\n') .. '\n\n' .. vim.fn.fnamemodify(vim.uv.cwd(), ':~') end,
  items = {
    pinned,
    recent,
    action('Restore session', function() require('persistence').load() end),
    action('Find file', function() require('telescope.builtin').find_files() end),
    action('Grep', function() require('telescope.builtin').live_grep() end),
    action('New file', 'enew'),
    action('Config', function() require('telescope.builtin').find_files { cwd = vim.fn.stdpath 'config' } end),
    action('Update plugins', function() vim.pack.update() end),
    action('Quit', 'qall'),
  },
  footer = 'type to filter · j/k to move · enter to open',
  content_hooks = {
    color_logo,
    starter.gen_hook.adding_bullet '│ ',
    starter.gen_hook.aligning('center', 'center'),
  },
}

vim.api.nvim_create_autocmd('User', {
  group = group,
  pattern = 'MiniStarterOpened',
  desc = 'Dashboard keys: j/k to move, file tree',
  callback = function(ev)
    vim.keymap.set('n', 'j', function() starter.update_current_item 'next' end, { buffer = ev.buf, desc = 'Next item' })
    vim.keymap.set('n', 'k', function() starter.update_current_item 'prev' end, { buffer = ev.buf, desc = 'Previous item' })
    -- neo-tree would try to reveal the dashboard itself as a file and ask to change directory: open the cwd instead
    local function tree() require('neo-tree.command').execute { toggle = true, dir = vim.uv.cwd() } end
    vim.keymap.set('n', '\\', tree, { buffer = ev.buf, desc = 'Toggle file tree' })
    require('config.keys').top('e', tree, 'Open file tree', { buffer = ev.buf })
  end,
})
