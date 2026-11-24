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
    map('gd', pick 'lsp_definitions', 'Go to definition')
    map('grr', pick 'lsp_references', 'Go to references')
    map('gri', pick 'lsp_implementations', 'Go to implementation')
    map('grt', pick 'lsp_type_definitions', 'Go to type definition')
    map('grD', vim.lsp.buf.declaration, 'Go to declaration')
    map('gO', pick 'lsp_document_symbols', 'Document symbols')
    map('gW', pick 'lsp_dynamic_workspace_symbols', 'Workspace symbols')

    -- Actions (LSP lives under gr*, Neovim's own convention)
    map('grn', vim.lsp.buf.rename, 'Rename')
    map('gra', vim.lsp.buf.code_action, 'Code action', { 'n', 'x' })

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
      require('config.keys').map(
        'toggle',
        'h',
        function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = buf }) end,
        'LSP: Inlay hints',
        { buffer = buf }
      )
    end
  end,
})

-- Servers (and tools) installed through Mason
---@type table<string, vim.lsp.Config>
local servers = {
  gopls = {},
  ts_ls = {
    -- Offer (and apply on accept) imports for symbols from modules not yet imported
    init_options = {
      preferences = {
        includeCompletionsForModuleExports = true,
        includeCompletionsForImportStatements = true,
        includeCompletionsWithInsertText = true,
        importModuleSpecifierPreference = 'shortest',
      },
    },
    -- Type-check plain .js files without a jsconfig.json, so undefined names are reported
    settings = { implicitProjectConfiguration = { checkJs = true } },
  },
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

-- TypeScript 7 ships a native (Go) compiler with its own language server and no
-- tsserver.js, so ts_ls cannot drive it. Pick the server per project:
--   workspace typescript >= 7  -> tsgo (`tsc --lsp --stdio` from the project's node_modules)
--   anything else              -> ts_ls
---@param bufnr integer
---@return integer major version of the workspace's typescript, 0 if none
local function workspace_ts_major(bufnr)
  for dir in vim.fs.parents(vim.api.nvim_buf_get_name(bufnr)) do
    local pkg = vim.fs.joinpath(dir, 'node_modules/typescript/package.json')
    if vim.uv.fs_stat(pkg) then
      local decoded = vim.json.decode(table.concat(vim.fn.readfile(pkg), '\n'), { luanil = { object = true } })
      return tonumber((decoded.version or ''):match '^(%d+)') or 0
    end
  end
  return 0
end

---@param name string
---@param native boolean attach only when the workspace uses native TypeScript
local function gate_by_ts_version(name, native)
  local orig = vim.lsp.config[name].root_dir
  vim.lsp.config(name, {
    root_dir = function(bufnr, on_dir)
      if (workspace_ts_major(bufnr) >= 7) == native then orig(bufnr, on_dir) end
    end,
  })
end

gate_by_ts_version('ts_ls', false)
gate_by_ts_version('tsgo', true)
vim.lsp.config('tsgo', {
  cmd = function(dispatchers, config)
    local tsc = vim.fs.joinpath(config.root_dir, 'node_modules/.bin/tsc')
    return vim.lsp.rpc.start({ tsc, '--lsp', '--stdio' }, dispatchers)
  end,
})
vim.lsp.enable 'tsgo'
