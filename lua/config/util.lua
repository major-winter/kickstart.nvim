local M = {}

---Expand `owner/repo` to a GitHub URL for vim.pack
---@param repo string
---@return string
function M.gh(repo) return 'https://github.com/' .. repo end

---Diagnostic icons by severity (ERROR, WARN, INFO, HINT), shared by the statusline and inline messages
---@return string[]
function M.diagnostic_icons() return vim.g.have_nerd_font and { '\u{f057} ', '\u{f071} ', '\u{f05a} ', '\u{f0eb} ' } or { 'E', 'W', 'I', 'H' } end

return M
