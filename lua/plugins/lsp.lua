local gh = require('config.util').gh

vim.pack.add {
  gh 'j-hui/fidget.nvim',
  gh 'neovim/nvim-lspconfig',
  gh 'mason-org/mason.nvim',
  gh 'mason-org/mason-lspconfig.nvim',
  gh 'WhoIsSethDaniel/mason-tool-installer.nvim',
}

-- Identical notifications are merged into one "(Nx) msg" popup; make them expire together (at the newest one's time)
-- instead of ticking the count down one by one. Runs before fidget prunes expired items on every tick.
local fidget_model = require 'fidget.notification.model'
local fidget_tick = fidget_model.tick
fidget_model.tick = function(now, state)
  for _, group in ipairs(state.groups) do
    local latest = {}
    for _, item in ipairs(group.items) do
      local key = item.content_key
      if key and item.expires_at > (latest[key] or 0) then latest[key] = item.expires_at end
    end
    for _, item in ipairs(group.items) do
      if item.content_key then item.expires_at = latest[item.content_key] end
    end
  end
  return fidget_tick(now, state)
end

-- Level line of a notification: same icons and colours as the statusline diagnostics
local level_icons = require('config.util').diagnostic_icons()
local function level_label(index, name) return (vim.g.have_nerd_font and level_icons[index] or '') .. name end

-- LSP progress + vim.notify popups, shown as a bordered dialog in the upper-right corner
require('fidget').setup {
  progress = { display = { render_limit = 5 } },
  notification = {
    override_vim_notify = true,
    configs = {
      default = vim.tbl_extend('force', require('fidget.notification').default_config, {
        name = false, -- no "Notifications ❰❰" line at the bottom
        icon = false,
        error_annote = level_label(1, 'ERROR'),
        warn_annote = level_label(2, 'WARN'),
        info_annote = level_label(3, 'INFO'),
        error_style = 'FidgetError',
        warn_style = 'FidgetWarn',
        info_style = 'FidgetInfo',
      }),
    },
    -- Wrap messages wider than the window instead of cutting them off (fidget's default is to truncate)
    -- align = 'annote': message lines start at the left edge, below the level ("WARN"), not indented by its width
    view = { reflow = 'hard', align = 'annote' },
    window = {
      align = 'top',
      h_align = 'left', -- text only; the window itself is put on the right below
      border = 'rounded',
      winblend = 0,
      normal_hl = 'FidgetNormal',
      border_hl = 'FidgetBorder',
      max_width = 80,
      x_padding = 1,
      y_padding = 1,
    },
  },
}

-- fidget's h_align moves the text and the window together. Keep the text left-aligned, but place the window on the right.
local fidget_window = require 'fidget.notification.window'
local window_position = fidget_window.get_window_position
fidget_window.get_window_position = function()
  local options = fidget_window.options
  local h_align = options.h_align
  options.h_align = 'right'
  local row, col, anchor, relative = window_position()
  options.h_align = h_align
  return row, col, anchor, relative
end

-- fidget's own reflow ('hard') splits by character count, so it breaks words mid-word and lets double-width characters (CJK, emoji)
-- overflow the window, where they get cut off. Pre-wrap messages at word boundaries by display width before handing them to fidget.
-- Words wider than a line (long paths, CJK text without spaces) are split per character. The width leaves room for fidget's margin.
local notify = vim.notify
local function wrap(line, width)
  local out, cur, cur_w, last_space = {}, '', 0, nil
  for _, ch in ipairs(vim.fn.split(line, '\\zs')) do
    local w = vim.fn.strdisplaywidth(ch)
    if cur_w + w > width then
      if ch:match '%s' then
        -- the overflowing character is a space: break right here
        table.insert(out, cur)
        cur, cur_w, last_space = '', 0, nil
        goto continue
      elseif last_space then
        table.insert(out, vim.trim(cur:sub(1, last_space)))
        cur = cur:sub(last_space + 1)
        cur_w = vim.fn.strdisplaywidth(cur)
      else
        table.insert(out, cur)
        cur, cur_w = '', 0
      end
      last_space = nil
    end
    cur, cur_w = cur .. ch, cur_w + w
    if ch:match '%s' then last_space = #cur end
    ::continue::
  end
  table.insert(out, cur)
  return table.concat(out, '\n')
end

-- fidget prints the level ("WARN") in front of the first line. Start with a blank line, so the level gets a line of its own.
local levels = vim.log.levels
local labelled = { [levels.DEBUG] = true, [levels.INFO] = true, [levels.WARN] = true, [levels.ERROR] = true }

vim.notify = function(msg, level, opts)
  if type(msg) == 'string' then
    local width = fidget_window.max_width() - 4
    local lines = vim.tbl_map(function(l) return wrap(l, width) end, vim.split(msg, '\n', { plain = true }))
    if labelled[level] or (opts and opts.annote) then table.insert(lines, 1, ' ') end -- a space: fidget drops empty lines
    msg = table.concat(lines, '\n')
  end
  return notify(msg, level, opts)
end

-- Implementation -> interface: LSP has no "go to super" request, so ask for references of the symbol under the cursor and keep
-- the hits that sit on the name of an interface / abstract-class member signature (treesitter decides which ones those are).
local signature_types = { method_signature = true, property_signature = true, abstract_method_signature = true }

---@param loc lsp.Location|lsp.LocationLink
---@param encoding string
local function is_signature_name(loc, encoding)
  local range = loc.range or loc.targetSelectionRange
  local bufnr = vim.uri_to_bufnr(loc.uri or loc.targetUri)
  vim.fn.bufload(bufnr)
  local row = range.start.line
  local line = vim.api.nvim_buf_get_lines(bufnr, row, row + 1, false)[1] or ''
  local col = vim.str_byteindex(line, encoding, range.start.character, false)
  -- bufload() does not necessarily run filetype detection, so resolve the parser language from the file name
  local lang = vim.treesitter.language.get_lang(vim.filetype.match { filename = vim.uri_to_fname(loc.uri or loc.targetUri) } or '')
  local ok, node = pcall(function()
    vim.treesitter.get_parser(bufnr, lang):parse()
    return vim.treesitter.get_node { bufnr = bufnr, pos = { row, col }, lang = lang }
  end)
  local parent = ok and node and node:parent()
  local name = parent and signature_types[parent:type()] and parent:field('name')[1]
  return name ~= nil and name ~= false and name:id() == node:id()
end

local function goto_interface_declaration()
  local client = vim.lsp.get_clients({ bufnr = 0, method = 'textDocument/references' })[1]
  if not client then return vim.notify('No LSP client with references support', vim.log.levels.WARN) end
  local params = vim.lsp.util.make_position_params(0, client.offset_encoding)
  params.context = { includeDeclaration = true }
  client:request('textDocument/references', params, function(err, result)
    if err then return vim.notify(err.message, vim.log.levels.ERROR) end
    local hits = vim.tbl_filter(function(loc) return is_signature_name(loc, client.offset_encoding) end, result or {})
    if #hits == 0 then return vim.notify('No interface declaration found for this symbol', vim.log.levels.INFO) end
    local function open(loc)
      vim.cmd "normal! m'"
      vim.lsp.util.show_document(loc, client.offset_encoding, { focus = true })
    end
    if #hits == 1 then return open(hits[1]) end
    vim.ui.select(hits, {
      prompt = 'Interface declarations',
      format_item = function(loc) return ('%s:%d'):format(vim.fn.fnamemodify(vim.uri_to_fname(loc.uri), ':~:.'), loc.range.start.line + 1) end,
    }, function(loc)
      if loc then open(loc) end
    end)
  end, 0)
end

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
    map('grI', goto_interface_declaration, 'Go to interface declaration (from implementation)')
    map('grD', vim.lsp.buf.declaration, 'Go to declaration')
    map('gO', pick 'lsp_document_symbols', 'Document symbols')
    map(
      'grf',
      function() require('telescope.builtin').lsp_document_symbols { symbols = { 'Function', 'Method', 'Constructor' } } end,
      'Functions and methods in file'
    )
    map('gW', pick 'lsp_dynamic_workspace_symbols', 'Workspace symbols')

    -- Actions (LSP lives under gr*, Neovim's own convention)
    map('grn', vim.lsp.buf.rename, 'Rename')
    map('gra', vim.lsp.buf.code_action, 'Code action', { 'n', 'x' })
    -- Frequent actions, also reachable straight from <Space>
    require('config.keys').top('r', vim.lsp.buf.rename, 'LSP: Rename symbol', { buffer = buf })
    require('config.keys').top('a', vim.lsp.buf.code_action, 'LSP: Code action', { buffer = buf, mode = { 'n', 'x' } })

    local client = vim.lsp.get_client_by_id(event.data.client_id)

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
  marksman = {}, -- Markdown: code actions (table of contents), link/heading navigation, rename
  ruff = {},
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
          library = vim.list_extend(vim.api.nvim_get_runtime_file('', true), {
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
  'stylua',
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
---@return string? dir the directory whose node_modules holds that typescript
local function workspace_ts(bufnr)
  for dir in vim.fs.parents(vim.api.nvim_buf_get_name(bufnr)) do
    local pkg = vim.fs.joinpath(dir, 'node_modules/typescript/package.json')
    if vim.uv.fs_stat(pkg) then
      local decoded = vim.json.decode(table.concat(vim.fn.readfile(pkg), '\n'), { luanil = { object = true } })
      return tonumber((decoded.version or ''):match '^(%d+)') or 0, dir
    end
  end
  return 0
end

-- tsgo's root_dir is the package-manager root, which can hold an older typescript than the package being edited
-- (monorepo). Remember which workspace's `tsc` triggered the attach so cmd runs the TS 7 binary, not the root's.
---@type table<string, string> root_dir -> path of the TS >= 7 `tsc`
local native_tsc = {}

---@param name string
---@param native boolean attach only when the workspace uses native TypeScript
local function gate_by_ts_version(name, native)
  local orig = vim.lsp.config[name].root_dir
  vim.lsp.config(name, {
    root_dir = function(bufnr, on_dir)
      local major, dir = workspace_ts(bufnr)
      if (major >= 7) ~= native then return end
      orig(bufnr, function(root)
        if native and dir then native_tsc[root] = vim.fs.joinpath(dir, 'node_modules/.bin/tsc') end
        on_dir(root)
      end)
    end,
  })
end

gate_by_ts_version('ts_ls', false)
gate_by_ts_version('tsgo', true)
vim.lsp.config('tsgo', {
  cmd = function(dispatchers, config)
    local tsc = native_tsc[config.root_dir] or vim.fs.joinpath(config.root_dir, 'node_modules/.bin/tsc')
    return vim.lsp.rpc.start({ tsc, '--lsp', '--stdio' }, dispatchers)
  end,
})
vim.lsp.enable 'tsgo'
