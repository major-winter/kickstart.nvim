local gh = require('config.util').gh

vim.pack.add {
  gh 'mfussenegger/nvim-dap',
  gh 'rcarriga/nvim-dap-ui',
  gh 'nvim-neotest/nvim-nio',
  gh 'jay-babu/mason-nvim-dap.nvim',
  gh 'leoluz/nvim-dap-go',
}

local dap = require 'dap'
local dapui = require 'dapui'

require('mason-nvim-dap').setup {
  automatic_installation = true,
  handlers = {},
  ensure_installed = { 'delve' },
}

---@diagnostic disable-next-line: missing-fields
dapui.setup {
  icons = { expanded = '▾', collapsed = '▸', current_frame = '*' },
  ---@diagnostic disable-next-line: missing-fields
  controls = {
    icons = {
      pause = '⏸',
      play = '▶',
      step_into = '⏎',
      step_over = '⏭',
      step_out = '⏮',
      step_back = 'b',
      run_last = '▶▶',
      terminate = '⏹',
      disconnect = '⏏',
    },
  },
}

dap.listeners.after.event_initialized['dapui_config'] = dapui.open
dap.listeners.before.event_terminated['dapui_config'] = dapui.close
dap.listeners.before.event_exited['dapui_config'] = dapui.close

require('dap-go').setup { delve = { detached = vim.fn.has 'win32' == 0 } }

-- Function keys for stepping, <leader>d for everything else
local map = vim.keymap.set
local keys = require 'config.keys'
map('n', '<F5>', dap.continue, { desc = 'Debug: start/continue' })
map('n', '<F1>', dap.step_into, { desc = 'Debug: step into' })
map('n', '<F2>', dap.step_over, { desc = 'Debug: step over' })
map('n', '<F3>', dap.step_out, { desc = 'Debug: step out' })
map('n', '<F7>', dapui.toggle, { desc = 'Debug: toggle UI' })

keys.map('debug', 'b', dap.toggle_breakpoint, 'Toggle breakpoint')
keys.map('debug', 'B', function() dap.set_breakpoint(vim.fn.input 'Breakpoint condition: ') end, 'Conditional breakpoint')
keys.map('debug', 'c', dap.continue, 'Continue')
keys.map('debug', 'i', dap.step_into, 'Step into')
keys.map('debug', 'o', dap.step_over, 'Step over')
keys.map('debug', 'O', dap.step_out, 'Step out')
keys.map('debug', 'r', dap.run_last, 'Run last')
keys.map('debug', 'x', dap.terminate, 'Terminate')
keys.map('debug', 'u', dapui.toggle, 'Toggle UI')
keys.map('debug', 't', function() require('dap-go').debug_test() end, 'Debug Go test')
