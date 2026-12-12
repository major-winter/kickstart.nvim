local gh = require('config.util').gh

vim.pack.add { gh 'stevearc/conform.nvim', gh 'mfussenegger/nvim-lint' }

-- markdownlint only reads a config from the project, so point both the linter and the formatter at the shared one
-- (~/.markdownlint.json disables MD013, the 80-column line-length rule)
local markdownlint_config = vim.fn.expand '~/.markdownlint.json'

-- Formatting
local format_on_save = {
  python = true,
  go = true,
  lua = true,
  javascript = true,
  javascriptreact = true,
  typescript = true,
  typescriptreact = true,
  json = true,
}

require('conform').setup {
  notify_on_error = true,
  format_on_save = function(bufnr)
    if format_on_save[vim.bo[bufnr].filetype] then return { timeout_ms = 1500 } end
  end,
  default_format_opts = { lsp_format = 'fallback' }, -- use the LSP when no formatter is configured
  formatters_by_ft = {
    lua = { 'stylua' },
    python = { 'ruff_format' },
    go = { 'goimports', 'gofmt', stop_after_first = true },
    javascript = { 'prettierd', 'prettier', stop_after_first = true },
    typescript = { 'prettierd', 'prettier', stop_after_first = true },
    javascriptreact = { 'prettierd', 'prettier', stop_after_first = true },
    typescriptreact = { 'prettierd', 'prettier', stop_after_first = true },
    json = { 'prettierd', 'prettier', stop_after_first = true },
    markdown = { 'markdownlint' }, -- `markdownlint --fix`: repairs spacing rules (blank lines around headings/lists, ...)
  },
  formatters = {
    markdownlint = { prepend_args = { '--config', markdownlint_config } },
  },
}
require('config.keys').top('=', function() require('conform').format { async = true } end, 'Format buffer', { mode = { 'n', 'v' } })
require('config.keys').map('code', 'f', function() require('conform').format { async = true } end, 'Format buffer', { mode = { 'n', 'v' } })

-- Linting
local lint = require 'lint'
lint.linters.markdownlint.args = { '--config', markdownlint_config, '--stdin' }
lint.linters_by_ft = {
  markdown = { 'markdownlint' },
  javascript = { 'eslint_d' },
  typescript = { 'eslint_d' },
  javascriptreact = { 'eslint_d' },
  typescriptreact = { 'eslint_d' },
  go = { 'golangcilint' },
}

vim.api.nvim_create_autocmd({ 'BufEnter', 'BufWritePost', 'InsertLeave' }, {
  group = vim.api.nvim_create_augroup('user-lint', { clear = true }),
  callback = function()
    -- Skip read-only buffers (e.g. LSP hover popups)
    if vim.bo.modifiable then lint.try_lint() end
  end,
})
require('config.keys').map('code', 'l', function() lint.try_lint() end, 'Lint buffer')
