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
map('n', '<F5>', dap.continue, { desc = 'Debug: start/continue' })
map('n', '<F1>', dap.step_into, { desc = 'Debug: step into' })
map('n', '<F2>', dap.step_over, { desc = 'Debug: step over' })
map('n', '<F3>', dap.step_out, { desc = 'Debug: step out' })
map('n', '<F7>', dapui.toggle, { desc = 'Debug: toggle UI' })

map('n', '<leader>db', dap.toggle_breakpoint, { desc = '[D]ebug: toggle [b]reakpoint' })
map('n', '<leader>dB', function() dap.set_breakpoint(vim.fn.input 'Breakpoint condition: ') end, { desc = '[D]ebug: conditional [B]reakpoint' })
map('n', '<leader>dc', dap.continue, { desc = '[D]ebug: [c]ontinue' })
map('n', '<leader>di', dap.step_into, { desc = '[D]ebug: step [i]nto' })
map('n', '<leader>do', dap.step_over, { desc = '[D]ebug: step [o]ver' })
map('n', '<leader>dO', dap.step_out, { desc = '[D]ebug: step [O]ut' })
map('n', '<leader>dr', dap.run_last, { desc = '[D]ebug: [r]un last' })
map('n', '<leader>dx', dap.terminate, { desc = '[D]ebug: terminate' })
map('n', '<leader>du', dapui.toggle, { desc = '[D]ebug: toggle [u]I' })
map('n', '<leader>dt', function() require('dap-go').debug_test() end, { desc = '[D]ebug Go [t]est' })
