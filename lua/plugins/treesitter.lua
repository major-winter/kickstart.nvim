local gh = require('config.util').gh

vim.pack.add {
  { src = gh 'nvim-treesitter/nvim-treesitter', version = 'main' },
  { src = gh 'nvim-treesitter/nvim-treesitter-textobjects', version = 'main' },
  gh 'windwp/nvim-ts-autotag',
  gh 'windwp/nvim-autopairs',
}

local ts = require 'nvim-treesitter'

ts.install {
  'bash',
  'c',
  'css',
  'diff',
  'dockerfile',
  'go',
  'gomod',
  'gosum',
  'html',
  'javascript',
  'json',
  'lua',
  'luadoc',
  'markdown',
  'markdown_inline',
  'python',
  'query',
  'sql',
  'toml',
  'tsx',
  'typescript',
  'vim',
  'vimdoc',
  'yaml',
}

---@param buf integer
---@param language string
local function attach(buf, language)
  if not vim.treesitter.language.add(language) then return end
  vim.treesitter.start(buf, language)
  -- Folds from the parser; diff windows keep foldmethod=diff
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    if not vim.wo[win].diff then
      vim.wo[win][0].foldmethod = 'expr'
      vim.wo[win][0].foldexpr = 'v:lua.vim.treesitter.foldexpr()'
    end
  end
  -- Treesitter indent only where the parser ships an indents query
  if vim.treesitter.query.get(language, 'indents') ~= nil then vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()" end
end

local available = ts.get_available()
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('user-treesitter', { clear = true }),
  callback = function(args)
    local language = vim.treesitter.language.get_lang(args.match)
    if not language then return end

    if vim.tbl_contains(ts.get_installed 'parsers', language) then
      attach(args.buf, language)
    elseif vim.tbl_contains(available, language) then
      -- Parser exists upstream but is not installed yet: install, then attach
      ts.install(language):await(function() attach(args.buf, language) end)
    else
      attach(args.buf, language)
    end
  end,
})

-- Textobjects: am/im function, ac/ic class (mini.ai keeps af/aa/ia/etc.)
require('nvim-treesitter-textobjects').setup { select = { lookahead = true }, move = { set_jumps = true } }
local select = require('nvim-treesitter-textobjects.select').select_textobject
for lhs, query in pairs { am = '@function.outer', im = '@function.inner', ac = '@class.outer', ic = '@class.inner' } do
  vim.keymap.set({ 'x', 'o' }, lhs, function() select(query, 'textobjects') end, { desc = 'Textobject ' .. query })
end

-- Motions: ]m/[m next/previous function start, ]M/[M function end, ]]/[[ class start (markdown keeps its own ]]/[[ for headings)
local move = require 'nvim-treesitter-textobjects.move'
for lhs, spec in pairs {
  [']m'] = { 'goto_next_start', '@function.outer', 'Next function start' },
  ['[m'] = { 'goto_previous_start', '@function.outer', 'Previous function start' },
  [']M'] = { 'goto_next_end', '@function.outer', 'Next function end' },
  ['[M'] = { 'goto_previous_end', '@function.outer', 'Previous function end' },
  [']]'] = { 'goto_next_start', '@class.outer', 'Next class start' },
  ['[['] = { 'goto_previous_start', '@class.outer', 'Previous class start' },
} do
  vim.keymap.set({ 'n', 'x', 'o' }, lhs, function() move[spec[1]](spec[2], 'textobjects') end, { desc = spec[3] })
end

require('nvim-ts-autotag').setup {}
require('nvim-autopairs').setup {}
