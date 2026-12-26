-- Source Control sidebar, like VS Code's: the changed files of the project's git repo in
-- "Merge Changes" / "Staged Changes" / "Changes", with stage / unstage / discard / commit.
-- It shares the left sidebar with the file explorer: the tab bar on top of both
-- ("Explorer | Source Control 3") switches between them with a click.
--   Space g e  show / hide        Ctrl+Shift+G  Source Control     Ctrl+Shift+E  Explorer
-- Inside: double-click / Enter = the changes side by side in the editor (tab "Diff <name>"), o = open file, s = stage,
-- u = unstage, d = discard, c = commit, R = refresh, right-click / m = menu, ? = keys, q = close.
-- git runs in the background, so a big repo never freezes the editor.
local M = {}

local FT = "sdsingh_scm"
local ns = vim.api.nvim_create_namespace("sdsingh_scm")
local GROUPS = {
  { id = "merge", title = "MERGE CHANGES" },
  { id = "staged", title = "STAGED CHANGES" },
  { id = "changes", title = "CHANGES" },
}
local CONFLICT = { DD = true, AU = true, UD = true, UA = true, DU = true, AA = true, UU = true }
local LETTER_HL = { M = "SidebarScmModified", A = "SidebarScmAdded", U = "SidebarScmAdded", D = "SidebarScmDeleted",
  R = "SidebarScmRenamed", C = "SidebarScmRenamed", T = "SidebarScmModified", ["!"] = "SidebarScmConflict" }

local state = { root = nil, data = {}, collapsed = {}, lines = {}, seq = 0 }

-- ── repo + git ────────────────────────────────────────────────────────────

--- git repo of the current project (LazyVim's root, else the working directory)
function M.root()
  local ok, dir = pcall(LazyVim.root)
  dir = ok and dir or vim.fn.getcwd()
  return vim.fs.root(dir, ".git")
end

local function abs(root, rel) return root .. "/" .. rel end

---@param args string[]
---@param cb? fun(ok: boolean, out: string, err: string)
local function git(root, args, cb)
  vim.system(vim.list_extend({ "git", "-C", root }, args), { text = true }, function(r)
    vim.schedule(function()
      if cb then cb(r.code == 0, r.stdout or "", r.stderr or "") end
    end)
  end)
end

local function fail(what, err)
  vim.notify(what .. " failed:\n" .. vim.trim(err), vim.log.levels.ERROR, { title = "Source Control" })
end

--- `git status --porcelain -z --branch` -> branch info and entries per group
local function parse(out)
  local data = { branch = "?", ahead = 0, behind = 0, merge = {}, staged = {}, changes = {}, count = 0 }
  local parts = vim.split(out, "\0", { plain = true })
  local seen = {}
  local i = 1
  while i <= #parts do
    local p = parts[i]
    if p:sub(1, 3) == "## " then
      local head = p:sub(4)
      data.branch = head:match("^No commits yet on (.+)$") or head:match("^(.-)%.%.%.") or head:match("^(%S+)") or head
      data.ahead = tonumber(head:match("ahead (%d+)")) or 0
      data.behind = tonumber(head:match("behind (%d+)")) or 0
      data.upstream = head:match("%.%.%.(%S+)")
    elseif #p > 3 then
      local x, y, path = p:sub(1, 1), p:sub(2, 2), p:sub(4)
      local orig
      if x == "R" or x == "C" then -- renamed: the old path is the next field
        orig = parts[i + 1]
        i = i + 1
      end
      seen[path] = true
      if CONFLICT[x .. y] then
        table.insert(data.merge, { path = path, letter = "!", group = "merge" })
      else
        if x ~= " " and x ~= "?" then
          table.insert(data.staged, { path = path, orig = orig, letter = x, group = "staged" })
        end
        if y ~= " " then
          table.insert(data.changes, { path = path, letter = y == "?" and "U" or y, group = "changes", untracked = y == "?" })
        end
      end
    end
    i = i + 1
  end
  for _, g in ipairs(GROUPS) do
    table.sort(data[g.id], function(a, b) return a.path < b.path end)
  end
  data.count = vim.tbl_count(seen)
  return data
end

-- ── drawing ───────────────────────────────────────────────────────────────

local function scm_buf()
  if state.buf and vim.api.nvim_buf_is_valid(state.buf) then return state.buf end
  for _, b in ipairs(vim.api.nvim_list_bufs()) do -- e.g. after the module was reloaded
    if vim.bo[b].filetype == FT then
      state.buf = b
      return b
    end
  end
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "hide"
  vim.bo[buf].swapfile = false
  vim.api.nvim_buf_set_name(buf, "Source Control")
  vim.bo[buf].filetype = FT -- after the name: FileType sets up the keys
  state.buf = buf
  return buf
end

local function wins()
  local list = {}
  if not (state.buf and vim.api.nvim_buf_is_valid(state.buf)) then return list end
  for _, w in ipairs(vim.fn.win_findbuf(state.buf)) do table.insert(list, w) end
  return list
end

--- the Source Control window in a tab page (default: the current one)
function M.win(tab)
  tab = tab or vim.api.nvim_get_current_tabpage()
  for _, w in ipairs(wins()) do
    if vim.api.nvim_win_get_tabpage(w) == tab then return w end
  end
end

local function icon(path)
  local ok, icons = pcall(require, "mini.icons")
  if not ok then return "", nil end
  local ic, hl = icons.get("file", path)
  return ic .. " ", hl
end

local function render()
  local buf = state.buf
  if not (buf and vim.api.nvim_buf_is_valid(buf)) then return end
  local data = state.root and state.data[state.root]
  -- keep the cursor on the same file across redraws
  local keep = {}
  for _, w in ipairs(wins()) do
    local item = state.lines[vim.api.nvim_win_get_cursor(w)[1]]
    keep[w] = item and (item.entry and (item.entry.group .. ":" .. item.entry.path) or item.group)
  end

  local lines, marks, items = {}, {}, {}
  local function add(text, item, hl)
    table.insert(lines, text)
    items[#lines] = item or false
    if hl then table.insert(marks, hl) end
  end

  if not state.root then
    add("  Not a git repository")
  elseif not data then
    add("  Loading…")
  else
    local sync = (data.ahead > 0 and (" ↑" .. data.ahead) or "") .. (data.behind > 0 and (" ↓" .. data.behind) or "")
    add("  " .. data.branch .. sync, { kind = "branch" })
    table.insert(marks, { #lines, 2, 2 + #" " + #data.branch, "SidebarScmBranch" })
    add("  c commit · s stage · m menu · ? keys", { kind = "hint" }, { #lines + 1, 0, -1, "Comment" })
    if data.count == 0 then
      add("")
      add("  No changes", { kind = "hint" })
      marks[#marks + 1] = { #lines, 0, -1, "Comment" }
    end
    for _, g in ipairs(GROUPS) do
      local entries = data[g.id]
      if #entries > 0 then
        local open = not state.collapsed[g.id]
        add((open and " ▾ " or " ▸ ") .. g.title, { kind = "group", group = g.id, count = #entries })
        table.insert(marks, { #lines, 0, -1, "SidebarScmGroup" })
        if open then
          for _, e in ipairs(entries) do
            local ic, ichl = icon(e.path)
            local name = vim.fn.fnamemodify(e.path, ":t")
            local dir = vim.fn.fnamemodify(e.path, ":h")
            dir = dir == "." and "" or dir
            local prefix = "    "
            local text = prefix .. ic .. name .. (dir ~= "" and ("  " .. dir) or "")
            add(text, { kind = "file", entry = e, group = g.id })
            local s = #prefix
            if ichl then table.insert(marks, { #lines, s, s + #ic, ichl }) end
            local ns_ = s + #ic
            table.insert(marks, { #lines, ns_, ns_ + #name, e.letter == "D" and "SidebarScmDeletedName" or "SidebarScmName" })
            if dir ~= "" then table.insert(marks, { #lines, ns_ + #name, -1, "Comment" }) end
          end
        end
      end
    end
  end

  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, m in ipairs(marks) do
    local row = m[1] - 1
    local stop = m[3] == -1 and #lines[m[1]] or m[3]
    pcall(vim.api.nvim_buf_set_extmark, buf, ns, row, m[2], { end_col = stop, hl_group = m[4] })
  end
  -- right-aligned: the count on a group, the status letter on a file
  for row, item in pairs(items) do
    if item and item.kind == "group" then
      vim.api.nvim_buf_set_extmark(buf, ns, row - 1, 0, { virt_text = { { " " .. item.count .. " ", "SidebarScmCount" } }, virt_text_pos = "right_align" })
    elseif item and item.kind == "file" then
      local l = item.entry.letter
      vim.api.nvim_buf_set_extmark(buf, ns, row - 1, 0, { virt_text = { { l .. " ", LETTER_HL[l] or "Comment" } }, virt_text_pos = "right_align" })
    end
  end
  state.lines = items

  for w, key in pairs(keep) do
    if key and vim.api.nvim_win_is_valid(w) then
      for row, item in pairs(items) do
        local k = item and (item.entry and (item.entry.group .. ":" .. item.entry.path) or item.group)
        if k == key then
          pcall(vim.api.nvim_win_set_cursor, w, { row, 0 })
          break
        end
      end
    end
  end
  vim.cmd.redrawstatus({ bang = true }) -- the count in the tab bar
end

-- ── refresh (on save, focus, git changes) ─────────────────────────────────

local watcher, watched_dir
-- One timer, reused: a stopped vim.defer_fn timer is never closed, so creating one per
-- refresh leaked a timer handle each time.
local debounce = assert(vim.uv.new_timer())

local function watch(root)
  git(root, { "rev-parse", "--absolute-git-dir" }, function(ok, out)
    local dir = ok and vim.trim(out) or nil
    if not dir or dir == watched_dir then return end
    if watcher then watcher:stop() watcher:close() end
    watcher, watched_dir = vim.uv.new_fs_event(), dir
    -- index / HEAD change when anything (lazygit, a terminal, a commit) touches the repo.
    -- *.lock files are git's own temporary files: they come and go with every git command.
    watcher:start(dir, {}, function(_, name)
      if name and not name:match("%.lock$")
        and (name == "index" or name:match("HEAD") or name:match("^refs")) then
        vim.schedule(function() M.refresh() end)
      end
    end)
  end)
end

function M.refresh()
  debounce:stop()
  debounce:start(150, 0, vim.schedule_wrap(function()
    local root = M.root()
    state.root = root
    if not root then return render() end
    watch(root)
    state.seq = state.seq + 1
    local seq = state.seq
    -- --no-optional-locks: a plain `git status` rewrites .git/index, which the watcher above
    -- sees as a change, which ran this again: an endless loop of git status in every Neovim.
    git(root, { "--no-optional-locks", "status", "--porcelain=v1", "-z", "--branch", "--untracked-files=all" }, function(ok, out, err)
      if seq ~= state.seq then return end
      if ok then
        state.data[root] = parse(out)
      else
        state.data[root] = nil
        vim.notify(vim.trim(err), vim.log.levels.WARN, { title = "Source Control" })
      end
      render()
    end)
  end))
end

-- ── the sidebar: switch between explorer and Source Control ───────────────

local function explorers(tab)
  local list = {}
  for _, p in ipairs(Snacks.picker.get({ source = "explorer" })) do
    local w = p.layout and p.layout.root and p.layout.root.win
    if w and vim.api.nvim_win_is_valid(w) and vim.api.nvim_win_get_tabpage(w) == tab then
      table.insert(list, { picker = p, win = w })
    end
  end
  return list
end

local function setup_win(win)
  local wo = vim.wo[win]
  wo.number, wo.relativenumber, wo.signcolumn, wo.foldcolumn = false, false, "no", "0"
  wo.statuscolumn, wo.list, wo.wrap, wo.spell, wo.cursorline = "", false, false, false, true
  wo.winfixwidth, wo.winfixbuf = true, true
  wo.winbar = "%!v:lua.SidebarTabs.bar()"
  wo.winhighlight = "Normal:SnacksPickerList,NormalNC:SnacksPickerList,EndOfBuffer:SnacksPickerList,CursorLine:SnacksPickerListCursorLine"
end

--- show Source Control in the sidebar (closes the explorer in this tab)
---@param opts? { focus?: boolean }
function M.show(opts)
  local focus = not opts or opts.focus ~= false
  local tab = vim.api.nvim_get_current_tabpage()
  local back = vim.api.nvim_get_current_win()
  local width = 40
  for _, e in ipairs(explorers(tab)) do
    width = vim.api.nvim_win_get_width(e.win)
    e.picker:close()
  end
  local win = M.win(tab)
  if not win then
    local buf = scm_buf()
    win = vim.api.nvim_open_win(buf, false, { split = "left", win = -1, width = width })
    setup_win(win)
  end
  M.refresh()
  if focus then
    vim.api.nvim_set_current_win(win)
  elseif vim.api.nvim_win_is_valid(back) and back ~= win then
    vim.api.nvim_set_current_win(back)
  end
  return win
end

--- close the Source Control sidebar in this tab
function M.hide()
  local win = M.win()
  if not win then return end
  if #vim.tbl_filter(function(w) return vim.api.nvim_win_get_config(w).relative == "" end,
      vim.api.nvim_tabpage_list_wins(0)) == 1 then
    vim.cmd("rightbelow vnew") -- never close the last window
  end
  vim.api.nvim_win_close(win, true)
end

--- show the file explorer in the sidebar (closes Source Control in this tab)
---@param reveal? string file to select in the explorer
function M.show_explorer(reveal)
  local tab = vim.api.nvim_get_current_tabpage()
  if #explorers(tab) > 0 and not reveal then
    return explorers(tab)[1].picker:focus()
  end
  M.hide()
  if reveal and #explorers(tab) > 0 then return Snacks.explorer.reveal({ file = reveal }) end
  local ok, root = pcall(LazyVim.root)
  Snacks.explorer({
    cwd = ok and root or nil,
    -- a new explorer first selects the current buffer: select the wanted file after that
    on_show = reveal and function()
      vim.defer_fn(function() Snacks.explorer.reveal({ file = reveal }) end, 100)
    end or nil,
  })
end

function M.toggle()
  if M.win() then M.hide() else M.show() end
end

-- the tab bar on top of the explorer and of Source Control
-- (the globals SidebarTabs / SidebarTabClick that call these are in lua/plugins/explorer.lua, so
-- they exist even when the explorer opens at startup, before this file is loaded)
function M.bar()
  if not state.setup_done then vim.schedule(M.setup) end -- explorer shown before VeryLazy
  local win = vim.g.statusline_winid
  local scm = vim.api.nvim_win_is_valid(win) and vim.bo[vim.api.nvim_win_get_buf(win)].filetype == FT
  local data = state.root and state.data[state.root]
  if not state.root and not state.pending then -- first draw: find the repo and count its changes
    state.pending = true
    vim.schedule(M.refresh)
  end
  local n = data and data.count or 0
  local function tab(id, label, active)
    return ("%%%d@v:lua.SidebarTabClick@%s %s %%X"):format(id, active and "%#SidebarTabActive#" or "%#SidebarTab#", label)
  end
  return "%#SidebarTabFill#" .. tab(1, " Explorer", not scm) .. "%#SidebarTabFill# "
    .. tab(2, "󰊢 Source Control" .. (n > 0 and ("%#SidebarTabBadge# " .. n .. " ") or ""), scm) .. "%#SidebarTabFill#"
end

function M.click(id, _, button)
  if button ~= "l" then return end
  if id == 2 then M.show() else M.show_explorer() end
end

-- ── actions ───────────────────────────────────────────────────────────────

local function cursor_item()
  if vim.bo.filetype ~= FT then return nil end
  return state.lines[vim.api.nvim_win_get_cursor(0)[1]] or nil
end

--- absolute path of the file on the cursor line (for the file right-click helpers)
function M.current_path()
  local item = cursor_item()
  return item and item.entry and state.root and abs(state.root, item.entry.path) or nil
end

local function after(what)
  return function(ok, _, err)
    if not ok then fail(what, err) end
    vim.cmd("silent! checktime") -- reload buffers whose files changed on disk
    M.refresh()
  end
end

local function entries_of(item)
  local data = state.data[state.root]
  if not item or not data then return {} end
  if item.kind == "file" then return { item.entry } end
  if item.kind == "group" then return data[item.group] end
  return {}
end

local function paths(list)
  local out = {}
  for _, e in ipairs(list) do
    table.insert(out, e.path)
    if e.orig then table.insert(out, e.orig) end
  end
  return out
end

local function editor_window()
  return require("config.task_jump").editor_window(vim.api.nvim_get_current_win())
end

M.actions = {}

function M.actions.open_file(item)
  item = item or cursor_item()
  if not (item and item.entry) then return end
  local file = abs(state.root, item.entry.path)
  if not vim.uv.fs_stat(file) then
    return vim.notify(item.entry.path .. " is deleted", vim.log.levels.INFO, { title = "Source Control" })
  end
  vim.api.nvim_set_current_win(editor_window())
  vim.cmd.edit(vim.fn.fnameescape(file))
end

function M.actions.open_changes(item)
  item = item or cursor_item()
  if not item then return end
  if item.kind == "group" then
    state.collapsed[item.group] = not state.collapsed[item.group]
    return render()
  end
  if not item.entry then return end
  local e = item.entry
  if e.untracked or e.group == "merge" then return M.actions.open_file(item) end -- nothing to compare yet
  M.open_diff(e)
end

-- ── the diff: in the editor area, next to the sidebar ─────────────────────
-- BEFORE (left, read-only) and AFTER (right). For a change that isn't staged, AFTER is your
-- real file, so you can keep editing it. Its tab reads "Diff <name>" while the diff is open.
-- q (or opening another diff, or showing another file there) closes it.

local diff ---@type { before_win: integer, after_win: integer, after_buf: integer, scratch: integer[], prev_buf?: integer }?
local diff_n = 0

function M.close_diff()
  local d = diff
  diff = nil
  if not d then return end
  pcall(vim.api.nvim_del_augroup_by_name, "sdsingh_scm_diff")
  if vim.api.nvim_buf_is_valid(d.after_buf) then
    vim.b[d.after_buf].sdsingh_diff = nil
    pcall(vim.keymap.del, "n", "q", { buffer = d.after_buf })
  end
  if vim.api.nvim_win_is_valid(d.after_win) then
    vim.api.nvim_win_call(d.after_win, function() vim.cmd("diffoff") end)
    vim.wo[d.after_win].winbar = ""
    -- a read-only AFTER side (staged change): show what was there before
    if vim.tbl_contains(d.scratch, vim.api.nvim_win_get_buf(d.after_win)) then
      local back = d.prev_buf and vim.api.nvim_buf_is_valid(d.prev_buf) and d.prev_buf or vim.api.nvim_create_buf(true, false)
      pcall(vim.api.nvim_win_set_buf, d.after_win, back)
    end
  end
  if vim.api.nvim_win_is_valid(d.before_win) and #vim.api.nvim_tabpage_list_wins(vim.api.nvim_win_get_tabpage(d.before_win)) > 1 then
    pcall(vim.api.nvim_win_close, d.before_win, true)
  end
  for _, b in ipairs(d.scratch) do
    if vim.api.nvim_buf_is_valid(b) and #vim.fn.win_findbuf(b) == 0 then pcall(vim.api.nvim_buf_delete, b, { force = true }) end
  end
  vim.cmd.redrawtabline()
end

local function scratch(lines, path, label, listed)
  diff_n = diff_n + 1
  local b = vim.api.nvim_create_buf(listed, true)
  vim.api.nvim_buf_set_lines(b, 0, -1, false, lines)
  vim.bo[b].modifiable, vim.bo[b].bufhidden = false, "wipe"
  pcall(vim.api.nvim_buf_set_name, b, ("scm-diff://%d/%s (%s)"):format(diff_n, path, label))
  local ft = vim.filetype.match({ filename = path })
  if ft then vim.bo[b].filetype = ft end -- colours only: language servers skip these buffers
  return b
end

local function show_lines(root, rev, cb)
  git(root, { "show", rev }, function(ok, out)
    local lines = ok and vim.split(out, "\n", { plain = true }) or {}
    if lines[#lines] == "" then table.remove(lines) end
    cb(lines)
  end)
end

function M.open_diff(e)
  local root = state.root
  local staged = e.group == "staged"
  local name = vim.fn.fnamemodify(e.path, ":t")
  -- not staged: index -> your file. staged: last commit -> index
  local before_rev = staged and ("HEAD:" .. (e.orig or e.path)) or (":" .. e.path)
  show_lines(root, before_rev, function(before)
    local function build(after_lines)
      M.close_diff()
      local sidebar = vim.api.nvim_get_current_win()
      local ed = require("config.task_jump").editor_window(sidebar)
      vim.api.nvim_set_current_win(ed)
      local d = { scratch = {}, prev_buf = vim.api.nvim_win_get_buf(ed) }
      if after_lines then -- staged change or deleted file: a read-only copy
        d.after_buf = scratch(after_lines, e.path, staged and "staged" or "deleted", true)
        table.insert(d.scratch, d.after_buf)
        vim.api.nvim_win_set_buf(ed, d.after_buf)
      else
        vim.cmd.edit(vim.fn.fnameescape(abs(root, e.path)))
        d.after_buf = vim.api.nvim_get_current_buf()
      end
      d.after_win = ed
      local before_buf = scratch(before, e.orig or e.path, staged and "HEAD" or "index", false)
      table.insert(d.scratch, before_buf)
      vim.cmd("leftabove vsplit")
      d.before_win = vim.api.nvim_get_current_win()
      vim.api.nvim_win_set_buf(d.before_win, before_buf)
      for _, w in ipairs({ d.before_win, d.after_win }) do
        vim.api.nvim_win_call(w, function() vim.cmd("diffthis") end)
      end
      vim.wo[d.before_win].winbar = "%#DiffSideBefore# ◀ BEFORE %* "
        .. (staged and "Last commit (HEAD)" or "Staged / last commit (index)")
      vim.wo[d.after_win].winbar = "%#DiffSideAfter# AFTER ▶ %* "
        .. (staged and "Staged (index)" or (after_lines and "Deleted" or "Your file (working tree)"))
      vim.b[d.after_buf].sdsingh_diff = name
      diff = d
      local close = function() M.close_diff() end
      for _, b in ipairs({ before_buf, d.after_buf }) do
        vim.keymap.set("n", "q", close, { buffer = b, nowait = true, desc = "Close the diff" })
      end
      local group = vim.api.nvim_create_augroup("sdsingh_scm_diff", { clear = true })
      -- closing either side, or showing another file in the AFTER window, ends the diff
      vim.api.nvim_create_autocmd("WinClosed", { group = group, pattern = { tostring(d.before_win), tostring(d.after_win) },
        callback = function() vim.schedule(M.close_diff) end })
      vim.api.nvim_create_autocmd("BufWinLeave", { group = group, buffer = d.after_buf,
        callback = function() vim.schedule(M.close_diff) end })
      vim.api.nvim_set_current_win(d.after_win)
      pcall(vim.cmd, "normal! gg]c") -- first change
      vim.cmd.redrawtabline()
    end
    if staged and e.letter == "D" then return build({}) end
    if staged then return show_lines(root, ":" .. e.path, build) end
    if e.letter == "D" then return build({}) end
    build(nil)
  end)
end

function M.actions.stage(item)
  item = item or cursor_item()
  local list = vim.tbl_filter(function(e) return e.group ~= "staged" end, entries_of(item))
  if #list == 0 then return end
  git(state.root, vim.list_extend({ "add", "-A", "--" }, paths(list)), after("Stage"))
end

function M.actions.unstage(item)
  item = item or cursor_item()
  local list = vim.tbl_filter(function(e) return e.group == "staged" end, entries_of(item))
  if #list == 0 then return end
  git(state.root, vim.list_extend({ "restore", "--staged", "--" }, paths(list)), after("Unstage"))
end

function M.actions.stage_all() M.actions.stage({ kind = "group", group = "changes" }) end
function M.actions.unstage_all() M.actions.unstage({ kind = "group", group = "staged" }) end

function M.actions.discard(item)
  item = item or cursor_item()
  local list = vim.tbl_filter(function(e) return e.group == "changes" end, entries_of(item))
  if #list == 0 then return end
  local tracked = vim.tbl_filter(function(e) return not e.untracked end, list)
  local untracked = vim.tbl_filter(function(e) return e.untracked end, list)
  local what = #list == 1 and list[1].path or (#list .. " files")
  local msg = untracked[1] and #tracked == 0 and ("Delete " .. what .. "? It is not in git, so this cannot be undone.")
    or ("Discard the changes in " .. what .. "? This cannot be undone."
      .. (#untracked > 0 and ("\n" .. #untracked .. " new file(s) will be deleted.") or ""))
  vim.ui.select({ untracked[1] and #tracked == 0 and "Delete" or "Discard changes", "Cancel" },
    { prompt = msg }, function(choice)
      if not choice or choice == "Cancel" then return end
      for _, e in ipairs(untracked) do vim.fn.delete(abs(state.root, e.path)) end
      if #tracked > 0 then
        git(state.root, vim.list_extend({ "restore", "--worktree", "--" }, paths(tracked)), after("Discard"))
      else
        after("Delete")(true, "", "")
      end
    end)
end

function M.actions.discard_all() M.actions.discard({ kind = "group", group = "changes" }) end

function M.actions.commit()
  local root = state.root
  local data = root and state.data[root]
  if not data then return end
  local function ask(stage_all)
    vim.ui.input({ prompt = stage_all and "Commit message (all changes)" or "Commit message (staged changes)" }, function(msg)
      if not msg or vim.trim(msg) == "" then return end
      local function commit()
        git(root, { "commit", "-m", msg }, function(ok, out, err)
          if ok then
            vim.notify(vim.split(vim.trim(out), "\n")[1], vim.log.levels.INFO, { title = "Committed" })
          else
            fail("Commit", err ~= "" and err or out)
          end
          M.refresh()
        end)
      end
      if stage_all then
        git(root, { "add", "-A" }, function(ok, _, err)
          if ok then commit() else fail("Stage", err) end
        end)
      else
        commit()
      end
    end)
  end
  if #data.merge > 0 then
    return vim.notify("Resolve the merge conflicts first (stage each file when it is fixed)", vim.log.levels.WARN,
      { title = "Source Control" })
  end
  if #data.staged > 0 then return ask(false) end
  if #data.changes == 0 then
    return vim.notify("Nothing to commit", vim.log.levels.INFO, { title = "Source Control" })
  end
  vim.ui.select({ "Stage all changes and commit them", "Cancel" }, { prompt = "There are no staged changes" },
    function(choice) if choice and choice:match("^Stage") then ask(true) end end)
end

local function remote(args, label)
  local root = state.root
  vim.notify(label .. "…", vim.log.levels.INFO, { title = "Source Control" })
  git(root, args, function(ok, out, err)
    if ok then
      vim.notify(vim.trim(err ~= "" and err or out) ~= "" and vim.trim(err ~= "" and err or out) or "Done",
        vim.log.levels.INFO, { title = label })
    else
      fail(label, err)
    end
    vim.cmd("silent! checktime")
    M.refresh()
  end)
end
function M.actions.pull() remote({ "pull" }, "Pull") end
function M.actions.push()
  local data = state.data[state.root]
  if data and not data.upstream then
    return remote({ "push", "-u", "origin", "HEAD" }, "Push (new branch)")
  end
  remote({ "push" }, "Push")
end

function M.actions.copy(kind) FileMenu.copy_path(kind) end
function M.actions.copy_relative() M.actions.copy("relative") end
function M.actions.copy_full() M.actions.copy("full") end
function M.actions.gitignore() FileMenu.gitignore() end
function M.actions.reveal()
  local file = M.current_path()
  if file then M.show_explorer(file) end
end
function M.actions.history()
  local file = M.current_path()
  if not file then return end
  vim.cmd("DiffviewFileHistory " .. vim.fn.fnameescape(file))
end
function M.actions.lazygit() Snacks.lazygit({ cwd = state.root }) end
function M.actions.refresh() M.refresh() end

function M.actions.keys()
  vim.notify(table.concat({
    "Enter / double-click   open the changes (diff); on a group: fold",
    "o                      open the file",
    "s or +                 stage (on a group: all of it)",
    "u or -                 unstage",
    "d                      discard changes (new files: delete)",
    "c                      commit",
    "R                      refresh",
    "m / right-click        menu (pull, push, copy path, history …)",
    "q                      close",
  }, "\n"), vim.log.levels.INFO, { title = "Source Control keys" })
end

-- ── right-click menu ──────────────────────────────────────────────────────

local menu_item
function M.run(name) M.actions[name](menu_item) end

local function entry(label, name)
  vim.cmd(("anoremenu ScmMenu.%s <Cmd>lua require('config.scm').run('%s')<CR>"):format(
    label:gsub(" ", "\\ "):gsub("%.", "\\."), name))
end
local sep_n = 0
local function sep()
  sep_n = sep_n + 1
  vim.cmd(("anoremenu ScmMenu.-%d- <Nop>"):format(sep_n))
end

function M.menu()
  menu_item = cursor_item()
  pcall(function() require("config.hover").close() end)
  pcall(vim.cmd, "aunmenu ScmMenu")
  local item = menu_item
  if item and item.kind == "file" then
    local e = item.entry
    if not e.untracked and e.group ~= "merge" then entry("Open Changes", "open_changes") end
    entry("Open File", "open_file")
    sep()
    if e.group == "staged" then
      entry("Unstage Changes", "unstage")
    else
      entry(e.group == "merge" and "Mark as Resolved (Stage)" or "Stage Changes", "stage")
    end
    if e.group == "changes" then entry(e.untracked and "Delete File" or "Discard Changes", "discard") end
    sep()
    entry("Copy Path", "copy_full")
    entry("Copy Relative Path", "copy_relative")
    entry("Reveal in Explorer", "reveal")
    if not e.untracked then entry("File History", "history") end
    entry("Add to .gitignore", "gitignore")
    sep()
  elseif item and item.kind == "group" then
    if item.group == "staged" then
      entry("Unstage All Changes", "unstage")
    else
      entry("Stage All Changes", "stage")
      if item.group == "changes" then entry("Discard All Changes", "discard") end
    end
    sep()
  end
  entry("Commit…", "commit")
  entry("Pull", "pull")
  entry("Push", "push")
  sep()
  entry("Refresh", "refresh")
  entry("Open lazygit", "lazygit")
  entry("Keys…", "keys")
  vim.cmd("popup ScmMenu")
end

-- right-click: put the cursor on the clicked row first
function M.on_right_click()
  local pos = vim.fn.getmousepos()
  if pos.winid ~= 0 and pos.winid ~= vim.api.nvim_get_current_win() then vim.api.nvim_set_current_win(pos.winid) end
  if pos.line > 0 and pos.winid == vim.api.nvim_get_current_win() then
    pcall(vim.api.nvim_win_set_cursor, 0, { pos.line, 0 })
  end
  M.menu()
end

-- ── setup ─────────────────────────────────────────────────────────────────

local function colors()
  local function hl(name) return vim.api.nvim_get_hl(0, { name = name, link = false }) end
  local set = vim.api.nvim_set_hl
  local title = hl("Title").fg
  set(0, "SidebarTabActive", { fg = title, bold = true, underline = true, sp = title })
  set(0, "SidebarTab", { fg = hl("Comment").fg })
  set(0, "SidebarTabFill", {})
  set(0, "SidebarTabBadge", { fg = hl("Normal").bg or 0x1a1b26, bg = hl("DiagnosticInfo").fg, bold = true })
  set(0, "SidebarScmGroup", { fg = hl("Title").fg, bold = true })
  set(0, "SidebarScmBranch", { link = "Directory" })
  set(0, "SidebarScmCount", { link = "Comment" })
  set(0, "SidebarScmName", {})
  set(0, "SidebarScmModified", { fg = hl("DiagnosticWarn").fg })
  set(0, "SidebarScmAdded", { fg = hl("DiagnosticOk").fg })
  set(0, "SidebarScmDeleted", { fg = hl("DiagnosticError").fg })
  set(0, "SidebarScmDeletedName", { strikethrough = true, fg = hl("Comment").fg })
  set(0, "SidebarScmRenamed", { fg = hl("DiagnosticInfo").fg })
  set(0, "SidebarScmConflict", { fg = hl("DiagnosticError").fg, bold = true })
end

local function on_buffer(buf)
  local function map(lhs, fn, desc) vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true, desc = desc }) end
  local a = M.actions
  map("<CR>", function() a.open_changes() end, "Open changes / fold group")
  map("<2-LeftMouse>", function() a.open_changes() end, "Open changes / fold group")
  -- a click on a group header folds it, like VS Code. On release, so Neovim handles the click
  -- itself first (cursor, tab bar, scrollbar…)
  map("<LeftRelease>", function()
    local pos = vim.fn.getmousepos()
    if pos.winid ~= vim.api.nvim_get_current_win() or pos.line < 1 then return end
    local item = state.lines[pos.line]
    if item and item.kind == "group" and vim.api.nvim_win_get_cursor(0)[1] == pos.line then a.open_changes(item) end
  end, "Fold group")
  map("o", function() a.open_file() end, "Open file")
  map("s", function() a.stage() end, "Stage")
  map("+", function() a.stage() end, "Stage")
  map("u", function() a.unstage() end, "Unstage")
  map("-", function() a.unstage() end, "Unstage")
  map("d", function() a.discard() end, "Discard changes")
  map("c", function() a.commit() end, "Commit")
  map("R", function() M.refresh() end, "Refresh")
  map("m", M.menu, "Menu")
  map("<RightMouse>", M.on_right_click, "Menu")
  map("?", function() a.keys() end, "Keys")
  map("q", M.hide, "Close Source Control")
end

function M.setup()
  if state.setup_done then return end
  state.setup_done = true
  colors()
  local group = vim.api.nvim_create_augroup("sdsingh_scm", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = colors })
  vim.api.nvim_create_autocmd("FileType", { group = group, pattern = FT, callback = function(ev) on_buffer(ev.buf) end })
  vim.api.nvim_create_autocmd({ "BufWritePost", "FocusGained", "DirChanged", "TermLeave" }, {
    group = group,
    callback = function() M.refresh() end,
  })
  -- the explorer and Source Control share the sidebar: opening one closes the other
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = "snacks_picker_list",
    callback = function()
      vim.schedule(function()
        local tab = vim.api.nvim_get_current_tabpage()
        if #explorers(tab) > 0 and M.win(tab) then
          local win = M.win(tab)
          pcall(vim.api.nvim_win_close, win, true)
        end
      end)
    end,
  })
  vim.api.nvim_create_autocmd("User", { group = group, pattern = "DiffviewViewClosed", callback = function() M.refresh() end })
end

return M
