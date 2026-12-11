-- Right-click menu in the task panel (list and output): restart / stop / start the task,
-- copy its name or command, open its output, remove it from the list.
-- `m` opens the same menu from the keyboard. Wired up in lua/plugins/tasks.lua.
local M = {}

local STATUS = function() return require("overseer.constants").STATUS end

--- the task on the clicked / cursor line of the list, or the task whose output this is
local function current_task()
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].filetype == "OverseerList" then
    local sb = require("overseer.task_list.sidebar").get()
    return sb and sb:get_task_from_line() or nil
  end
  for _, t in ipairs(require("overseer").list_tasks({ include_ephemeral = true })) do
    if t:get_bufnr() == buf then return t end
  end
end

local target ---@type overseer.Task?

local function run(name)
  if target then require("overseer.action_util").run_task_action(target, name) end
end

local function copy(text, what)
  vim.fn.setreg("+", text)
  vim.fn.setreg('"', text)
  vim.notify(("Copied %s: %s"):format(what, text), vim.log.levels.INFO, { title = "Tasks" })
end

M.actions = {
  restart = function() run("restart") end,
  stop = function() run("stop") end,
  start = function() run("start") end,
  output = function() run("open float") end,
  remove = function() run("dispose") end,
  copy_name = function() if target then copy(target.name, "task name") end end,
  copy_cmd = function()
    if not target then return end
    local cmd = target.cmd
    copy(type(cmd) == "table" and table.concat(cmd, " ") or tostring(cmd), "command")
  end,
}

local function item(label, name)
  vim.cmd(("anoremenu TaskMenu.%s <Cmd>lua require('config.task_menu').actions.%s()<CR>"):format(
    label:gsub(" ", "\\ "):gsub("%.", "\\."), name))
end

function M.popup()
  target = current_task()
  if not target then return end
  pcall(function() require("config.hover").close() end)
  pcall(vim.cmd, "aunmenu TaskMenu")
  local s = STATUS()
  if target.status == s.RUNNING then
    item("Stop Task", "stop")
    item("Restart Task", "restart")
  elseif target.status == s.PENDING then
    item("Start Task", "start")
  else
    item("Run Again", "restart")
  end
  vim.cmd("anoremenu TaskMenu.-1- <Nop>")
  item("Copy Task Name", "copy_name")
  item("Copy Command", "copy_cmd")
  vim.cmd("anoremenu TaskMenu.-2- <Nop>")
  item("Show Output", "output")
  item("Remove from List", "remove")
  vim.cmd("popup TaskMenu")
end

-- right-click: select the clicked task first (in the list), then show the menu
function M.on_right_click()
  local pos = vim.fn.getmousepos()
  if pos.winid ~= 0 and pos.winid ~= vim.api.nvim_get_current_win() then
    vim.api.nvim_set_current_win(pos.winid)
  end
  if vim.bo.filetype == "OverseerList" and pos.line > 0 then
    pcall(vim.api.nvim_win_set_cursor, 0, { pos.line, 0 })
  end
  M.popup()
end

function M.attach(buf)
  vim.keymap.set("n", "<RightMouse>", M.on_right_click, { buffer = buf, desc = "Task menu" })
  vim.keymap.set("n", "m", M.popup, { buffer = buf, desc = "Task menu" })
end

return M
