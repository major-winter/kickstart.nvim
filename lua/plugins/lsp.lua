local gh = require('config.util').gh

vim.pack.add {
  gh 'j-hui/fidget.nvim',
  gh 'neovim/nvim-lspconfig',
  gh 'mason-org/mason.nvim',
  gh 'mason-org/mason-lspconfig.nvim',
  gh 'WhoIsSethDaniel/mason-tool-installer.nvim',
}

require('fidget').setup {} -- LSP progress

vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('user-lsp-attach', { clear = true }),
  callback = function(event)
    local buf = event.buf
    local function map(keys, func, desc, mode) vim.keymap.set(mode or 'n', keys, func, { buffer = buf, desc = 'LSP: ' .. desc }) end
    local function pick(name)
      return function() require('telescope.builtin')[name]() end
    end

    -- Navigation (Telescope pickers; <C-t> jumps back)
    map('gd', pick 'lsp_definitions', '[G]oto [D]efinition')
    map('grd', pick 'lsp_definitions', '[G]oto [D]efinition')
    map('grr', pick 'lsp_references', '[G]oto [R]eferences')
    map('gri', pick 'lsp_implementations', '[G]oto [I]mplementation')
    map('grt', pick 'lsp_type_definitions', '[G]oto [T]ype definition')
    map('grD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
    map('gO', pick 'lsp_document_symbols', 'Document symbols')
    map('gW', pick 'lsp_dynamic_workspace_symbols', 'Workspace symbols')

    -- Actions
    map('grn', vim.lsp.buf.rename, '[R]e[n]ame')
    map('gra', vim.lsp.buf.code_action, 'Code [A]ction', { 'n', 'x' })
    map('<leader>cr', vim.lsp.buf.rename, '[C]ode [R]ename')
    map('<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction', { 'n', 'x' })

    local client = vim.lsp.get_client_by_id(event.data.client_id)

    -- Highlight references of the word under the cursor while idle
    if client and client:supports_method('textDocument/documentHighlight', buf) then
      local group = vim.api.nvim_create_augroup('user-lsp-highlight', { clear = false })
      vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, { buffer = buf, group = group, callback = vim.lsp.buf.document_highlight })
      vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, { buffer = buf, group = group, callback = vim.lsp.buf.clear_references })
      vim.api.nvim_create_autocmd('LspDetach', {
        group = vim.api.nvim_create_augroup('user-lsp-detach', { clear = true }),
        callback = function(ev)
          vim.lsp.buf.clear_references()
          vim.api.nvim_clear_autocmds { group = 'user-lsp-highlight', buffer = ev.buf }
        end,
      })
    end

    if client and client:supports_method('textDocument/inlayHint', buf) then
      map('<leader>th', function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = buf }) end, '[T]oggle inlay [H]ints')
    end
  end,
})

-- Servers (and tools) installed through Mason
---@type table<string, vim.lsp.Config>
local servers = {
  gopls = {},
  ts_ls = {},
  jsonls = {},
  ruff = {},
  stylua = {}, -- not an LSP: installed through the same list, used by conform
  basedpyright = {
    settings = { basedpyright = { analysis = { typeCheckingMode = 'off' } } },
  },
  lua_ls = {
    on_init = function(client)
      client.server_capabilities.documentFormattingProvider = false -- stylua formats Lua

      -- Respect a project's own .luarc.json
      if client.workspace_folders then
        local path = client.workspace_folders[1].name
        if path ~= vim.fn.stdpath 'config' and (vim.uv.fs_stat(path .. '/.luarc.json') or vim.uv.fs_stat(path .. '/.luarc.jsonc')) then return end
      end

      client.config.settings.Lua = vim.tbl_deep_extend('force', client.config.settings.Lua, {
        runtime = { version = 'LuaJIT', path = { 'lua/?.lua', 'lua/?/init.lua' } },
        workspace = {
          checkThirdParty = false,
          library = vim.tbl_extend('force', vim.api.nvim_get_runtime_file('', true), {
            '${3rd}/luv/library',
            '${3rd}/busted/library',
          }),
        },
      })
    end,
    settings = { Lua = { format = { enable = false } } },
  },
}

require('mason').setup {}

local ensure_installed = vim.tbl_keys(servers)
vim.list_extend(ensure_installed, {
  -- formatters
  'prettierd',
  'prettier',
  'goimports',
  -- linters
  'eslint_d',
  'golangci-lint',
  'markdownlint',
  -- debuggers
  'delve',
})
require('mason-tool-installer').setup { ensure_installed = ensure_installed }

for name, config in pairs(servers) do
  vim.lsp.config(name, config)
  vim.lsp.enable(name)
end
