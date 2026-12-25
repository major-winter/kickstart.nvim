-- Entry point. Everything lives under lua/config (core) and lua/plugins (plugins).
vim.loader.enable()

-- Leaders must be set before any plugin or mapping is defined
vim.g.mapleader = ' '
vim.g.maplocalleader = ','

-- Set to true if your terminal uses a Nerd Font (enables icons)
vim.g.have_nerd_font = true

require 'config.options'
require 'config.cmdline' -- after options: needs ui2
require 'config.diagnostics'
require 'config.pack' -- build hooks, must run before the first vim.pack.add
require 'plugins'
require 'config.keymaps'
require 'config.autocmds'
