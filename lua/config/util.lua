local M = {}

---Expand `owner/repo` to a GitHub URL for vim.pack
---@param repo string
---@return string
function M.gh(repo) return 'https://github.com/' .. repo end

return M
