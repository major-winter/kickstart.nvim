-- Motion (mini.animate, part of mini.nvim): short and only where it helps the eye follow a jump.
-- Window open/close/resize stay instant. The scroll maps in config/keymaps.lua cooperate with it (`centered`).
local animate = require 'mini.animate'

animate.setup {
  cursor = { timing = animate.gen_timing.quadratic { easing = 'out', duration = 80, unit = 'total' } },
  scroll = {
    timing = animate.gen_timing.quadratic { easing = 'out', duration = 120, unit = 'total' },
    subscroll = animate.gen_subscroll.equal { max_output_steps = 30 },
  },
  resize = { enable = false },
  open = { enable = false },
  close = { enable = false },
}

vim.api.nvim_create_autocmd('TermOpen', {
  group = vim.api.nvim_create_augroup('user-animate', { clear = true }),
  desc = 'No animation in terminals',
  callback = function(ev) vim.b[ev.buf].minianimate_disable = true end,
})

require('config.keys').map('toggle', 'a', function()
  vim.g.minianimate_disable = not vim.g.minianimate_disable
  vim.notify('Animation ' .. (vim.g.minianimate_disable and 'off' or 'on'))
end, 'Animation')
