-- Mouse-hover tooltips, like VS Code. Rest the mouse on:
--   * a task in the task panel        -> full task name, status, command, folder
--   * a file in the file explorer     -> full file name and path
--   * a file in the diff view's list  -> full file name, path and git status
--   * code (a variable, function, type …) -> what the language server knows about it, like
--     Zed / VS Code: its declaration, type and doc comment, plus any error or warning there
-- Each "provider" turns (window, line) into tooltip lines; the first that answers wins.
local M = {}
local api = vim.api
local MOUSEMOVE = vim.keycode("<MouseMove>")
local DELAY = 300 -- ms the mouse must rest before a tooltip opens (VS Code-like)
local CODE_DELAY = 500 -- code: a bit longer, so moving the mouse across code doesn't flash popups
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

------------------------------------------------------------ code hover ----

-- the word under the mouse in a code window with a language server that can hover, as
-- { key, buf, lnum (1-based), col (0-based byte) }
local function code_target(pos)
  if pos.winid == 0 or pos.line < 1 or not api.nvim_win_is_valid(pos.winid) then return end
  if api.nvim_win_get_config(pos.winid).relative ~= "" then return end
  local buf = api.nvim_win_get_buf(pos.winid)
  if vim.bo[buf].buftype ~= "" or #vim.lsp.get_clients({ bufnr = buf, method = "textDocument/hover" }) == 0 then return end
  local text = api.nvim_buf_get_lines(buf, pos.line - 1, pos.line, false)[1] or ""
  local col = pos.column -- 1-based byte; past the end of the line there's no character
  if not text:sub(col, col):match("[%w_]") then return end
  local s = col
  while s > 1 and text:sub(s - 1, s - 1):match("[%w_]") do s = s - 1 end
  return { key = ("code:%d:%d:%d"):format(buf, pos.line, s), buf = buf, lnum = pos.line, col = col - 1, text = text }
end

-- errors / warnings covering that spot, as markdown lines
local SEVERITY = { "Error", "Warning", "Info", "Hint" }
local function diagnostic_lines(t)
  local lines = {}
  for _, d in ipairs(vim.diagnostic.get(t.buf, { lnum = t.lnum - 1 })) do
    local last = d.end_lnum and d.end_lnum > d.lnum and math.huge or (d.end_col or d.col + 1)
    if t.col >= d.col and t.col < math.max(last, d.col + 1) then
      table.insert(lines, ("**%s**: %s"):format(SEVERITY[d.severity] or "Note", (d.message:gsub("\n", " "))))
    end
  end
  if #lines > 0 then table.insert(lines, "---") end
  return lines
end

local function open_code_tip(key, lines)
  while lines[#lines] and (lines[#lines]:match("^%s*$") or lines[#lines] == "---") do table.remove(lines) end
  while lines[1] and lines[1]:match("^%s*$") do table.remove(lines, 1) end
  if #lines == 0 then return end
  local titles = {} -- "### function foo" -> "function foo", shown as a title
  for i, l in ipairs(lines) do
    local h = l:match("^#+%s+(.*)")
    if h then lines[i], titles[#titles + 1] = h, i end
  end
  local max_w = math.min(100, vim.o.columns - 4)
  local width = 10
  for _, l in ipairs(lines) do width = math.max(width, vim.fn.strdisplaywidth(l)) end
  width = math.min(width, max_w)
  local height = 0
  for _, l in ipairs(lines) do height = height + math.max(1, math.ceil(vim.fn.strdisplaywidth(l) / width)) end
  height = math.min(height, 20)
  M.close()
  local buf = api.nvim_create_buf(false, true)
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "markdown" -- code blocks get syntax colours
  for _, i in ipairs(titles) do
    api.nvim_buf_set_extmark(buf, api.nvim_create_namespace("hover_tip"), i - 1, 0, { end_col = #lines[i], hl_group = "Title" })
  end
  tip.win = api.nvim_open_win(buf, false, {
    relative = "mouse", row = 1, col = 1, width = width, height = height,
    style = "minimal", border = "rounded", focusable = false, zindex = 60, noautocmd = true,
  })
  vim.wo[tip.win].wrap = true
  vim.wo[tip.win].conceallevel = 2 -- hide the ``` and ** markup
  vim.wo[tip.win].winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder"
  tip.key = key
end

local request_id = 0
local function show_code_tip(t)
  request_id = request_id + 1
  local id = request_id
  local diag = diagnostic_lines(t)
  vim.lsp.buf_request_all(t.buf, "textDocument/hover", function(client)
    return {
      textDocument = { uri = vim.uri_from_bufnr(t.buf) },
      position = { line = t.lnum - 1, character = vim.str_utfindex(t.text, client.offset_encoding, t.col, false) },
    }
  end, function(results)
    -- only if the mouse is still on the same word and nothing newer was asked
    if id ~= request_id then return end
    local now = code_target(vim.fn.getmousepos())
    if not now or now.key ~= t.key then return end
    local lines = vim.list_extend({}, diag)
    for _, r in pairs(results or {}) do
      local contents = r.result and r.result.contents
      if contents and not vim.tbl_isempty(contents) then
        vim.list_extend(lines, vim.lsp.util.convert_input_to_markdown_lines(contents))
        break
      end
    end
    open_code_tip(t.key, lines)
  end)
end

local function on_mouse_move()
  local pos = vim.fn.getmousepos()
  local t = find(pos.winid, pos.line, pos.winrow)
  if not t then
    local c = code_target(pos)
    if not c then
      request_id = request_id + 1 -- drop an answer that's still on its way
      return M.close()
    end
    if c.key == tip.key and tip.win and api.nvim_win_is_valid(tip.win) then return end
    M.close()
    timer:stop()
    timer:start(CODE_DELAY, 0, vim.schedule_wrap(function()
      local now = code_target(vim.fn.getmousepos())
      if now and now.key == c.key then show_code_tip(now) end
    end))
    return
  end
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
