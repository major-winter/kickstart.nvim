local gh = require('config.util').gh

vim.pack.add { gh 'MeanderingProgrammer/render-markdown.nvim' }

local nerd = vim.g.have_nerd_font

require('render-markdown').setup {
  file_types = { 'markdown' },
  heading = { width = 'full', icons = not nerd and { '' } or nil, sign = false },
  code = { sign = false, style = nerd and 'full' or 'normal', width = 'block', left_pad = 1, right_pad = 1, border = 'thin' },
  bullet = { icons = not nerd and { '•', '◦', '▪', '▫' } or nil },
  checkbox = {
    unchecked = { icon = not nerd and '☐' or nil },
    checked = { icon = not nerd and '☑' or nil },
  },
}

require('config.keys').map('toggle', 'm', '<cmd>RenderMarkdown toggle<CR>', 'Markdown render')
