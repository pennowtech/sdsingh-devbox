-- Mouse-hover tooltips, like VS Code. Rest the mouse on:
--   * a task in the task panel        -> full task name, status, command, folder
--   * a file in the file explorer     -> full file name and path
--   * a file in the diff view's list  -> full file name, path and git status
-- Each "provider" turns (window, line) into tooltip lines; the first that answers wins.
local M = {}
local api = vim.api
local MOUSEMOVE = vim.keycode("<MouseMove>")
local DELAY = 300 -- ms the mouse must rest before a tooltip opens (VS Code-like)
local tip = { win = nil, key = nil }
local timer = assert(vim.uv.new_timer())

---@alias HoverTip { key: string, lines: string[] }
---@type (fun(winid: integer, lnum: integer, winrow: integer): HoverTip?)[]
M.providers = {}

function M.close()
  if tip.win and api.nvim_win_is_valid(tip.win) then pcall(api.nvim_win_close, tip.win, true) end
  tip.win, tip.key = nil, nil
end

---@param t HoverTip
function M.open(t, win_opts)
  local lines = t.lines
  local width = 0
  for _, l in ipairs(lines) do width = math.max(width, vim.fn.strdisplaywidth(l)) end
  width = math.min(width, math.max(20, vim.o.columns - 6))
  local height = 0
  for _, l in ipairs(lines) do height = height + math.max(1, math.ceil(vim.fn.strdisplaywidth(l) / width)) end
  local buf = api.nvim_create_buf(false, true)
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].bufhidden = "wipe"
  api.nvim_buf_set_extmark(buf, api.nvim_create_namespace("hover_tip"), 0, 0, { end_col = #lines[1], hl_group = "Title" })
  tip.win = api.nvim_open_win(buf, false, vim.tbl_extend("force", {
    width = width, height = height, style = "minimal", border = "rounded",
    focusable = false, zindex = 60, noautocmd = true,
  }, win_opts))
  vim.wo[tip.win].wrap = true
  vim.wo[tip.win].winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder"
  tip.key = t.key
end

local function find(winid, lnum, winrow)
  if lnum < 1 or not api.nvim_win_is_valid(winid) then return end
  for _, provider in ipairs(M.providers) do
    local ok, t = pcall(provider, winid, lnum, winrow)
    if ok and t then return t end
  end
end

local function on_mouse_move()
  local pos = vim.fn.getmousepos()
  local t = find(pos.winid, pos.line, pos.winrow)
  if not t then return M.close() end
  if t.key == tip.key and tip.win and api.nvim_win_is_valid(tip.win) then return end
  M.close()
  -- wait until the mouse rests on the same item
  timer:stop()
  timer:start(DELAY, 0, vim.schedule_wrap(function()
    local now = vim.fn.getmousepos()
    local again = find(now.winid, now.line, now.winrow)
    if again and again.key == t.key then M.open(again, { relative = "mouse", row = 1, col = 1 }) end
  end))
end

-- K: the same tooltip for the item under the cursor
function M.show_at_cursor()
  local win = api.nvim_get_current_win()
  local t = find(win, api.nvim_win_get_cursor(0)[1], vim.fn.winline())
  if not t then return false end
  M.close()
  M.open(t, { relative = "cursor", row = 1, col = 0 })
  tip.key = "cursor"
  api.nvim_create_autocmd({ "CursorMoved", "BufLeave", "WinLeave", "InsertEnter" }, { once = true, callback = M.close })
  return true
end

------------------------------------------------------------- providers ----

local function rel(path)
  local ok, root = pcall(LazyVim.root)
  root = ok and root or vim.fn.getcwd()
  if path:sub(1, #root + 1) == root .. "/" then return path:sub(#root + 2) end
  return vim.fn.fnamemodify(path, ":~")
end

-- file explorer (snacks)
table.insert(M.providers, function(winid, _, winrow)
  if vim.bo[api.nvim_win_get_buf(winid)].filetype ~= "snacks_picker_list" then return end
  for _, picker in ipairs(Snacks.picker.get({ source = "explorer", tab = false })) do
    if picker.list.win.win == winid then
      local item = picker.list:get(picker.list:row2idx(winrow))
      if not item or not item.file then return end
      local path = vim.fn.fnamemodify(item.file, ":p"):gsub("/$", "")
      local lines = { vim.fn.fnamemodify(path, ":t"), rel(path) }
      if item.dir then lines[2] = lines[2] .. "/" end
      return { key = "explorer:" .. path, lines = lines }
    end
  end
end)

-- diff view file list
local STATUS = { M = "modified", A = "added", D = "deleted", R = "renamed", C = "copied", U = "conflict", ["?"] = "untracked", T = "type changed" }
table.insert(M.providers, function(winid, lnum)
  local ft = vim.bo[api.nvim_win_get_buf(winid)].filetype
  if ft ~= "DiffviewFiles" and ft ~= "DiffviewFileHistory" then return end
  local view = require("diffview.lib").get_current_view()
  local comp = view and view.panel.components and view.panel.components.comp:get_comp_on_line(lnum)
  if not comp then return end
  local entry = comp.name == "file" and comp.context or (comp.name == "dir_name" and comp.parent.context)
  if not entry or not entry.path then return end
  local lines = { vim.fn.fnamemodify(entry.path, ":t"), entry.path .. (comp.name == "dir_name" and "/" or "") }
  if entry.status then
    local kind = entry.kind == "staged" and "staged" or entry.kind == "working" and "not staged" or nil
    table.insert(lines, (STATUS[entry.status] or entry.status) .. (kind and (" · " .. kind) or ""))
  end
  if entry.oldpath and entry.oldpath ~= entry.path then table.insert(lines, "was: " .. entry.oldpath) end
  return { key = "diffview:" .. lnum .. ":" .. entry.path, lines = lines }
end)

function M.setup()
  vim.o.mousemoveevent = true -- ask the terminal to report mouse movement
  local pending = false
  vim.on_key(function(key)
    if key ~= MOUSEMOVE then
      -- any key press or click hides the tooltip (e.g. right-click opening a menu)
      if tip.win and key ~= "" then
        timer:stop()
        vim.schedule(M.close)
      end
      return
    end
    if pending then return end
    pending = true
    vim.defer_fn(function() -- at most one check every 50 ms
      pending = false
      pcall(on_mouse_move)
    end, 50)
  end, api.nvim_create_namespace("hover_tip_onkey"))
end

return M
