local icons = require('config.util').diagnostic_icons()
local severity = vim.diagnostic.severity

vim.diagnostic.config {
  update_in_insert = false,
  severity_sort = true,
  float = { border = 'rounded', source = 'if_many' },
  underline = { severity = { min = severity.WARN } },
  virtual_text = {
    spacing = 2,
    prefix = function(diagnostic) return vim.trim(icons[diagnostic.severity]) .. ' ' end,
  },
  -- Colour the line number instead of using the sign column: that is one cell wide and belongs to the git signs
  signs = {
    text = { [severity.ERROR] = '', [severity.WARN] = '', [severity.INFO] = '', [severity.HINT] = '' },
    numhl = {
      [severity.ERROR] = 'DiagnosticError',
      [severity.WARN] = 'DiagnosticWarn',
      [severity.INFO] = 'DiagnosticInfo',
      [severity.HINT] = 'DiagnosticHint',
    },
  },
  virtual_lines = false,
  -- Open the float after jumping with [d / ]d
  jump = {
    on_jump = function(_, bufnr) vim.diagnostic.open_float { bufnr = bufnr, scope = 'cursor', focus = false } end,
  },
}
