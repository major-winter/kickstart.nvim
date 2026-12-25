-- Headless check of the keymap scheme. Run after full startup:
--   nvim --headless -c 'luafile tests/keys_test.lua'
local failures = {}
local function check(ok, msg)
  if not ok then table.insert(failures, msg) end
end
local function finish()
  if #failures > 0 then
    io.stdout:write('FAIL\n  ' .. table.concat(failures, '\n  ') .. '\n')
    vim.cmd 'cquit 1'
  else
    io.stdout:write 'PASS\n'
    vim.cmd 'qall!'
  end
end

local ok_keys, keys = pcall(require, 'config.keys')
if not ok_keys then
  check(false, 'config.keys not loadable: ' .. tostring(keys))
  return finish()
end

-- Helper contract
check(not pcall(keys.map, 'nope', 'x', '', 'x'), 'keys.map accepts an undeclared group')
check(not pcall(keys.top, 'z', '', 'x'), 'keys.top accepts a non-whitelisted key')
check(not pcall(keys.map, 'search', 'Z', '', 'x', { shortcut = 'z' }), 'keys.map accepts a non-whitelisted shortcut')
for _, spec in ipairs(keys.which_key_spec()) do
  check(type(spec.group) == 'string', 'which_key_spec entry without group: ' .. vim.inspect(spec))
end

-- Layout: global maps
local function has(lhs, mode) return vim.fn.maparg(lhs, mode or 'n') ~= '' end
for _, lhs in ipairs {
  '<leader>cf',
  '<leader>cs',
  '<leader>cn',
  '<leader>cx',
  '<leader>cX',
  '<leader>gc',
  '<leader>gC',
  '<leader>gp',
  '<leader>xd',
  '<leader>f',
  '<leader>F',
  '<leader>.',
  '<leader>=',
  '<leader>G',
  '<leader>D',
  '<leader>ma',
  '<leader>mm',
  '<leader>1',
  '<leader>e',
  '<leader>sf',
  '<leader>sd',
  '<leader>sD',
  '<leader>ta',
} do
  check(has(lhs), 'missing ' .. lhs)
end
for _, lhs in ipairs {
  '<leader>cw',
  '<leader>cW',
  '<leader>gm',
  '<leader>q',
  '<leader>cd',
  '<C-e>',
  '<leader>ca',
  '<leader>cr',
  '<leader>sa',
  '<leader>se',
  '<leader>sx',
} do
  check(not has(lhs), 'should be removed: ' .. lhs)
end

check(not has('aa', 'o'), 'aa must stay free for the mini.ai argument textobject')

-- Shortcut pairs: the group key and its <leader> shortcut run the same action
for _, pair in ipairs { { 'sf', 'f' }, { 'sg', 'F' }, { 's.', '.' }, { 'cf', '=' }, { 'gs', 'G' }, { 'xd', 'D' } } do
  local group_map = vim.fn.maparg('<leader>' .. pair[1], 'n', false, true)
  local shortcut_map = vim.fn.maparg('<leader>' .. pair[2], 'n', false, true)
  check(group_map.desc ~= nil and group_map.desc == shortcut_map.desc, 'shortcut pair differs: <leader>' .. pair[1] .. ' / <leader>' .. pair[2])
end

-- Every global leader map is in a declared group or the top-level whitelist, with a bracket-free desc
local group_keys = {}
for _, g in pairs(keys.groups) do
  table.insert(group_keys, g.key)
end
local function leader_rest(lhs)
  if lhs:sub(1, 1) == ' ' then return lhs:sub(2) end
  return lhs:match '^<Space>(.*)$'
end
local function allowed(rest)
  if rest == ' ' or rest == '<Space>' then rest = '<leader>' end
  if vim.tbl_contains(keys.top_keys, rest) then return true end
  for _, k in ipairs(group_keys) do
    if rest:sub(1, #k) == k and #rest > #k then return true end
  end
  return false
end
local function scan(maps, where)
  for _, m in ipairs(maps) do
    local rest = leader_rest(m.lhs)
    if rest and rest ~= '' and m.desc then
      check(allowed(rest), where .. ' leader map outside the scheme: ' .. m.mode .. ' ' .. m.lhs)
      check(not m.desc:find '%[', where .. ' bracketed desc: ' .. m.lhs .. ' "' .. m.desc .. '"')
    end
  end
end
for _, mode in ipairs { 'n', 'x', 'o' } do
  scan(vim.api.nvim_get_keymap(mode), 'global')
end

-- Layout: buffer-local git maps (gitsigns attaches to a tracked file)
vim.cmd.edit(vim.fn.stdpath 'config' .. '/init.lua')
local function has_buf(lhs) return vim.fn.maparg(lhs, 'n', false, true).buffer == 1 end
-- gitsigns sets its status before running on_attach, so wait for a hunk map instead
local attached = vim.wait(5000, function() return has_buf '<leader>hs' end, 50)
check(attached, 'gitsigns did not attach to init.lua (no buffer-local <leader>hs)')
if attached then
  check(has_buf '<leader>gd', 'missing buffer-local <leader>gd')
  check(has_buf '<leader>gD', 'missing buffer-local <leader>gD')
  check(not has_buf '<leader>hd', 'should be removed: <leader>hd')
  for _, mode in ipairs { 'n', 'x' } do
    scan(vim.api.nvim_buf_get_keymap(0, mode), 'buffer')
  end
end

-- No helper warnings during startup
check(not vim.fn.execute('messages'):find 'keys:', 'keys: warnings in :messages')

finish()
