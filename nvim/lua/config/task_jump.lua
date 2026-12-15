-- Open a file:line[:col] from build output (task panel output, terminals) in the editor window.
--   double-click / Ctrl+click / gf / Enter on a line like
--     /src/app/Foo.cpp:42:7: error: …      src/main.rs:3:5      In file included from Bar.h:12,
-- Relative paths are tried against the task's folder (or the terminal's current folder), then
-- Neovim's. Long lines that the terminal wrapped are joined back first.
local M = {}

-- characters a path can have (no spaces, quotes, brackets, or ':')
local PATH = "[%w%._%-%+/~@=,]*[%w_%-%+~]"

local function exists(p)
  local st = p and vim.uv.fs_stat(p)
  return st and st.type == "file"
end

-- folders to resolve relative paths against
local function base_dirs(buf)
  local dirs = {}
  for _, t in ipairs(require("overseer").list_tasks({ include_ephemeral = true })) do
    if t:get_bufnr() == buf and t.cwd then table.insert(dirs, t.cwd) end
  end
  local pid = vim.b[buf].terminal_job_pid
  local cwd = pid and vim.uv.fs_readlink("/proc/" .. pid .. "/cwd")
  if cwd then table.insert(dirs, cwd) end
  table.insert(dirs, vim.fn.getcwd())
  return dirs
end

local function resolve(path, buf)
  path = path:gsub("^~", vim.env.HOME)
  if path:sub(1, 1) == "/" then return exists(path) and vim.fs.normalize(path) or nil end
  local dirs = base_dirs(buf)
  for _, dir in ipairs(dirs) do
    local full = vim.fs.normalize(dir .. "/" .. path)
    if exists(full) then return full end
  end
  -- relative to some sub-folder the build ran in (make -C, cd src && …): the project's
  -- tracked file whose path ends with it
  local rel = path:gsub("^%./", ""):gsub("^%.%./", "")
  for _, dir in ipairs(dirs) do
    local files = vim.fn.systemlist({ "git", "-C", dir, "ls-files", "--full-name", "--", "*" .. rel })
    if vim.v.shell_error == 0 and #files > 0 then
      local top = vim.fn.systemlist({ "git", "-C", dir, "rev-parse", "--show-toplevel" })[1]
      for _, f in ipairs(files) do
        if f == rel or f:sub(-#rel - 1) == "/" .. rel then return top .. "/" .. f end
      end
    end
  end
end

-- the cursor line, joined with its neighbours when the terminal wrapped it (a full-width line
-- continues on the next one); returns the text and the cursor's offset in it
local function logical_line(win, buf)
  local row, col = unpack(vim.api.nvim_win_get_cursor(win))
  local width = vim.api.nvim_win_get_width(win)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local function full(i) return lines[i] and vim.fn.strdisplaywidth(lines[i]) >= width - 1 end
  local first, last = row, row
  while first > 1 and full(first - 1) do first = first - 1 end
  while full(last) and lines[last + 1] do last = last + 1 end
  local offset = col
  for i = first, row - 1 do offset = offset + #lines[i] end
  return table.concat(lines, "", first, last), offset + 1
end

-- every file:line[:col] on the line that exists; the one under the cursor first
local function targets(text, cursor, buf)
  local found = {}
  local init = 1
  while true do
    local s, e, path, lnum, cnum = text:find("(" .. PATH .. "):(%d+):?(%d*)", init)
    if not s then break end
    init = e + 1
    local file = resolve(path, buf)
    if file then
      local t = { file = file, lnum = tonumber(lnum), col = tonumber(cnum) }
      if cursor >= s and cursor <= e then table.insert(found, 1, t) else table.insert(found, t) end
    end
  end
  return found
end

-- an ordinary editing window in this tab: the last one used, else any, else a new one
local function editor_window(panel_win)
  local function normal(w) -- a file window (or the start screen), not a panel or float
    if not w or w == 0 or w == panel_win or not vim.api.nvim_win_is_valid(w) then return false end
    if vim.api.nvim_win_get_config(w).relative ~= "" then return false end
    local b = vim.api.nvim_win_get_buf(w)
    return vim.bo[b].buftype == "" or vim.bo[b].filetype == "snacks_dashboard"
  end
  local prev = vim.fn.win_getid(vim.fn.winnr("#"))
  if normal(prev) then return prev end
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if normal(w) then return w end
  end
  vim.cmd("topleft new")
  return vim.api.nvim_get_current_win()
end

-- returns true if something was opened
M.editor_window = editor_window

function M.open_at_cursor()
  local win, buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
  local text, cursor = logical_line(win, buf)
  local t = targets(text, cursor, buf)[1]
  if not t then
    vim.notify("No file:line here", vim.log.levels.INFO, { title = "Open file" })
    return false
  end
  vim.api.nvim_set_current_win(editor_window(win))
  vim.cmd.edit(vim.fn.fnameescape(t.file))
  local last = vim.api.nvim_buf_line_count(0)
  vim.api.nvim_win_set_cursor(0, { math.min(t.lnum, last), math.max((t.col or 1) - 1, 0) })
  vim.cmd("normal! zz")
  return true
end

local function click_then_open()
  local pos = vim.fn.getmousepos()
  if pos.winid ~= 0 and pos.line > 0 then
    vim.api.nvim_set_current_win(pos.winid)
    vim.api.nvim_win_set_cursor(pos.winid, { pos.line, math.max(pos.column - 1, 0) })
  end
  M.open_at_cursor()
end
M.click_then_open = click_then_open

-- buffers whose file:line text should open on click
function M.is_output(buf)
  return vim.bo[buf].buftype == "terminal" or vim.bo[buf].filetype == "OverseerOutput"
end

-- opts.enter = false: leave Enter alone (plain terminals)
function M.attach(buf, opts)
  local o = { buffer = buf, desc = "Open file:line under the cursor" }
  vim.keymap.set("n", "<2-LeftMouse>", click_then_open, o)
  vim.keymap.set("n", "<C-LeftMouse>", click_then_open, o)
  vim.keymap.set("n", "gf", M.open_at_cursor, o)
  if not opts or opts.enter ~= false then vim.keymap.set("n", "<CR>", M.open_at_cursor, o) end
end

return M
