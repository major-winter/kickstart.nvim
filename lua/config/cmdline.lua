-- Floating command line: while typing a `:` command, show it in a box near the top instead of on the last line.
-- Search (`/`, `?`) and prompts stay at the bottom, so they never cover the matches.
-- Builds on the experimental ui2 (enabled in config/options.lua), which draws the command line in a window of its own: that window
-- is moved for the duration of the command. If a Neovim update breaks this, remove its `require` from init.lua.
local ui2 = require 'vim._core.ui2'
if not ui2.cmd then return end -- no UI, e.g. headless

local api = vim.api
local cmdline = ui2.cmd
local show, hide = cmdline.cmdline_show, cmdline.cmdline_hide
local floating = false

local function float()
  local width = math.min(80, vim.o.columns - 6)
  local row, col = 3, math.floor((vim.o.columns - width - 2) / 2)
  api.nvim_win_set_config(ui2.wins.cmd, {
    relative = 'editor',
    row = row,
    col = col,
    width = width,
    height = 1,
    border = 'rounded',
    title = ' Command ',
    title_pos = 'center',
    _cmdline_offset = 0, -- the built-in completion menu follows this window
  })
  vim.wo[ui2.wins.cmd].winhighlight = 'Normal:NormalFloat,Search:,CurSearch:,IncSearch:'
  vim.g.ui_cmdline_pos = { row + 3, col + 1 } -- blink.cmp's menu: start right below the box, aligned with its text
  floating = true
end

local function dock()
  floating = false
  vim.g.ui_cmdline_pos = nil
  local win = ui2.wins.cmd
  if not api.nvim_win_is_valid(win) then return end
  -- The values ui2 opens the window with
  api.nvim_win_set_config(win, {
    relative = 'laststatus',
    row = 1,
    col = 0,
    width = 10000,
    height = math.max(ui2.cmdheight, 1),
    border = 'none',
    title = '',
    hide = ui2.cmdheight == 0,
    _cmdline_offset = 0,
  })
  vim.wo[win].winhighlight = 'Normal:MsgArea,Search:,CurSearch:,IncSearch:'
end

cmdline.cmdline_show = function(content, pos, firstc, prompt, indent, level, hl_id)
  -- Only a fresh `:`. Nested lines (<C-r>=) stay in the box; multi-line blocks and expanded messages keep ui2's own layout.
  if not floating and firstc == ':' and level == 1 and cmdline.srow == 0 and cmdline.expand == 0 and not ui2.msg.cmd_on_key then float() end
  return show(content, pos, firstc, prompt, indent, level, hl_id)
end

cmdline.cmdline_hide = function(level, abort)
  hide(level, abort)
  if floating and cmdline.level == 0 then
    api.nvim_buf_set_lines(ui2.bufs.cmd, 0, -1, false, {}) -- don't leave the finished command on the last line
    dock()
  end
end
