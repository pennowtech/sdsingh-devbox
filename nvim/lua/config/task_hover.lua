-- Tooltip for the task panel (overseer list): hover a task with the mouse, or press K
-- on it, to see its full name, status, command and folder. Uses config/hover.lua.
local M = {}
local hover = require("config.hover")

local function task_at(winid, lnum)
  local ok, sidebar = pcall(require, "overseer.task_list.sidebar")
  local sb = ok and sidebar.get()
  if not sb or vim.api.nvim_win_get_buf(winid) ~= sb.bufnr then return end
  return (sb:get_task_from_line(lnum))
end

table.insert(hover.providers, 1, function(winid, lnum)
  local task = task_at(winid, lnum)
  if not task then return end
  local cmd = task.cmd
  if type(cmd) == "table" then cmd = table.concat(cmd, " ") end
  local lines = { task.name, "", "Status:  " .. tostring(task.status) }
  if cmd and cmd ~= "" and cmd ~= task.name then table.insert(lines, "Command: " .. cmd) end
  if task.cwd then table.insert(lines, "Folder:  " .. vim.fn.fnamemodify(task.cwd, ":~")) end
  return { key = "task:" .. winid .. ":" .. task.id .. ":" .. tostring(task.status), lines = lines }
end)

M.show_at_cursor = hover.show_at_cursor
M.setup = hover.setup

return M
