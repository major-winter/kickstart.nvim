-- The keymap scheme. Every <leader> map goes through here so the layout stays predictable:
--   keys.map(group, key, rhs, desc, opts)  -> <leader><group key><key>; opts.shortcut = 'x' also maps <leader>x
--   keys.top(key, rhs, desc, opts)         -> <leader><key>, only for keys in M.top_keys
-- Add a group by adding one entry to M.groups; which-key picks it up automatically.
local M = {}

---@type table<string, { key: string, name: string, color: string }> color = which-key icon color for the group's bullet
M.groups = {
  search = { key = 's', name = 'Search', color = 'azure' },
  git = { key = 'g', name = 'Git', color = 'orange' },
  hunk = { key = 'h', name = 'Git hunk', color = 'yellow' },
  code = { key = 'c', name = 'Code', color = 'green' },
  diag = { key = 'x', name = 'Diagnostics & lists', color = 'red' },
  debug = { key = 'd', name = 'Debug', color = 'purple' },
  toggle = { key = 't', name = 'Toggle', color = 'cyan' },
  marks = { key = 'm', name = 'Harpoon', color = 'orange' },
  window = { key = 'w', name = 'Window', color = 'azure' },
  buffer = { key = 'b', name = 'Buffer', color = 'green' },
  tab = { key = '<Tab>', name = 'Tab', color = 'cyan' },
  session = { key = 'S', name = 'Session', color = 'purple' },
}

-- The only keys allowed directly after <leader>: the most frequent actions
M.top_keys = { '<leader>', '/', '?', 'e', 'j', 'J', '1', '2', '3', '4', 'p', 'f', 'F', '.', 'r', 'a', '=', 'G', 'D' }

local seen = {}

---@class keys.Opts
---@field mode? string|string[]
---@field buffer? integer
---@field expr? boolean
---@field silent? boolean
---@field shortcut? string keys.map only: also map <leader><shortcut> (must be in M.top_keys)

---@param lhs string
---@param rhs string|function
---@param desc string
---@param opts? keys.Opts
local function set(lhs, rhs, desc, opts)
  opts = opts or {}
  local modes = opts.mode or 'n'
  if not opts.buffer then
    for _, mode in ipairs(type(modes) == 'table' and modes or { modes }) do
      if seen[mode .. lhs] then vim.notify('keys: duplicate ' .. mode .. ' ' .. lhs, vim.log.levels.WARN) end
      seen[mode .. lhs] = true
    end
  end
  vim.keymap.set(modes, lhs, rhs, { desc = desc, buffer = opts.buffer, expr = opts.expr, silent = opts.silent })
end

---@param group string id from M.groups
---@param key string
---@param rhs string|function
---@param desc string plain verb phrase, e.g. 'Stage hunk'
---@param opts? keys.Opts
function M.map(group, key, rhs, desc, opts)
  local g = M.groups[group]
  if not g then error('keys: unknown group ' .. tostring(group), 2) end
  if opts and opts.shortcut and not vim.tbl_contains(M.top_keys, opts.shortcut) then
    error('keys: shortcut <leader>' .. opts.shortcut .. ' is not a top-level key', 2)
  end
  set('<leader>' .. g.key .. key, rhs, desc, opts)
  if opts and opts.shortcut then set('<leader>' .. opts.shortcut, rhs, desc, opts) end
end

---@param key string one of M.top_keys
---@param rhs string|function
---@param desc string
---@param opts? keys.Opts
function M.top(key, rhs, desc, opts)
  if not vim.tbl_contains(M.top_keys, key) then error('keys: <leader>' .. key .. ' is not a top-level key', 2) end
  set('<leader>' .. key, rhs, desc, opts)
end

---which-key group labels, generated from M.groups
---@return table
function M.which_key_spec()
  local spec = {}
  for _, g in pairs(M.groups) do
    table.insert(spec, { '<leader>' .. g.key, group = g.name, mode = { 'n', 'v' }, icon = { icon = '●', color = g.color } })
  end
  return spec
end

return M
