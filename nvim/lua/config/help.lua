-- Space h: every shortcut from KEYMAPS.md, one tab per doc section.
-- KEYMAPS.md is the single source: add a row to one of its tables and it shows up here.
-- Tab / Shift+Tab (or l / h, ← / →, click a tab) switch tabs, / searches everything,
-- Enter runs the selected shortcut (in the window you came from), o / Ctrl+O opens the
-- handbook at that row, q closes.
local M = {}

local DOC = vim.fn.stdpath("config") .. "/KEYMAPS.md"
local ns = vim.api.nvim_create_namespace("keymap_help")

-- which column holds the key(s), per table header (first column's title)
local KEY_COLUMN = {
  ["Key"] = 1, ["Keys"] = 1, ["Object"] = 1, -- | Key | Does |
  ["Menu item"] = 1, ["Problem"] = 1, ["Style"] = 1, ["File"] = 1, ["Choice"] = 1, ["Item"] = 1, ["Field"] = 1,
  ["I want to…"] = 2, -- | I want to… | Press | More |
  ["Where"] = 2, -- | Where | How | Shows |
  ["You used"] = 2, -- | You used | Get it back with | Then |
}

-- shorter tab labels; sections not listed keep their heading
local SHORT = {
  ["How do I…?"] = "How do I…",
  ["VS Code shortcuts"] = "VS Code",
  ["Moving around"] = "Windows",
  ["Find and search"] = "Search",
  ["File explorer"] = "Explorer",
  ["Motions and jumps"] = "Motions",
  ["LSP and code"] = "LSP",
  ["Terminal and sessions"] = "Terminal",
  ["Completion menu"] = "Completion",
  ["Using this doc"] = "Help",
  ["Troubleshooting"] = "Problems",
  ["Config files"] = "Config",
}

local state = { tab = nil } -- remembers the last tab between openings

local function clean(text)
  text = text:gsub("%[([^%]]-)%]%([^)]-%)", "%1") -- [label](#link) -> label
  text = text:gsub("%*%*", ""):gsub("%*([^%*%s][^%*]-)%*", "%1"):gsub("`", ""):gsub("⭐", ""):gsub("\\|", "|")
  return vim.trim((text:gsub("%s+", " ")))
end

local function split_row(line)
  local cells = {}
  line = line:gsub("\\|", "\1") -- keep escaped pipes inside cells
  for cell in line:gmatch("|([^|]*)") do table.insert(cells, (cell:gsub("\1", "\\|"))) end
  if cells[#cells] and vim.trim(cells[#cells]) == "" then table.remove(cells) end
  return cells
end

local function parse()
  local items = {}
  local section, sub, group, header = "", "", nil, nil
  local lnum = 0
  for line in io.lines(DOC) do
    lnum = lnum + 1
    local h2, h3 = line:match("^## (.+)"), line:match("^### (.+)")
    if h2 then section, sub, header = clean(h2), "", nil end
    if h3 then sub, header = clean(h3), nil end
    if not line:match("^|") then
      header = nil
    elseif not header then
      header = clean(split_row(line)[1] or "")
      group = nil
    elseif not line:match("^|%s*:?%-%-") then
      local cells = split_row(line)
      local col = KEY_COLUMN[header]
      if col and cells[col] then
        local key = clean(cells[col])
        local rest = {}
        for i, c in ipairs(cells) do
          if i ~= col and clean(c) ~= "" then table.insert(rest, clean(c)) end
        end
        local is_howto = header == "I want to…"
        if key == "" and rest[1] and cells[1]:match("^%s*%*%*") then
          group = rest[1] -- bold group row inside the "How do I…?" table
        elseif key ~= "" then
          local desc = table.concat(rest, " · ")
          local heading = is_howto and (group or "") or sub
          local category = heading ~= "" and heading or section
          if is_howto then category = "? " .. category end
          table.insert(items, {
            text = section .. " " .. category .. " " .. key .. " " .. desc,
            section = section, heading = heading, category = category,
            key = key, desc = desc, file = DOC, pos = { lnum, 0 }, raw_key = cells[col],
          })
        end
      end
    end
  end
  return items
end

-- open the full handbook at the chosen row, in its own tab (q closes it)
local function open_doc(lnum)
  local buf = vim.fn.bufadd(DOC)
  -- no smooth-scroll animation and no "restore last position" jump: land straight on the row
  vim.b[buf].snacks_scroll = false
  vim.b[buf].lazyvim_last_loc = true
  vim.cmd("tab sbuffer " .. buf)
  vim.bo[buf].modifiable, vim.bo[buf].readonly = false, true
  vim.wo.cursorline = true
  lnum = math.min(lnum, vim.api.nvim_buf_line_count(buf))
  -- a few rows of context above; a fixed top line doesn't shift when markdown rendering kicks in
  local view = { lnum = lnum, col = 0, topline = math.max(1, lnum - 6) }
  vim.fn.winrestview(view)
  -- the new tab's window is resized once the UI settles and splitkeep=screen would shift it a row
  local win = vim.api.nvim_get_current_win()
  local id = vim.api.nvim_create_autocmd("WinResized", {
    callback = function()
      if vim.tbl_contains(vim.v.event.windows, win) and vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_call(win, function() vim.fn.winrestview(view) end)
      end
    end,
  })
  vim.defer_fn(function() pcall(vim.api.nvim_del_autocmd, id) end, 500)
  vim.keymap.set("n", "q", "<cmd>tabclose<cr>", { buffer = buf, desc = "Close the handbook" })
end

----------------------------------------------------------- run (Enter) ----

local origin_win -- the window Space h was opened from: shortcuts run there

local NAMED = {
  space = "Space", enter = "CR", esc = "Esc", tab = "Tab", backspace = "BS", del = "Del", delete = "Del",
  left = "Left", right = "Right", up = "Up", down = "Down", home = "Home", ["end"] = "End",
  pageup = "PageUp", pagedown = "PageDown",
}
local MOD = { ctrl = "C", alt = "M", shift = "S" }

-- "Ctrl+Shift+B" -> "<C-S-b>", "Space o w" -> "<Space>ow", "g d" -> "gd"; nil if it isn't keys
local function to_lhs(text)
  local out = {}
  for token in vim.trim(text):gmatch("%S+") do
    local parts = vim.split(token, "+", { plain = true, trimempty = false })
    if token:sub(-1) == "+" then parts = vim.list_slice(parts, 1, #parts - 2) table.insert(parts, "+") end
    local base = table.remove(parts)
    local mods = {}
    for _, m in ipairs(parts) do
      local mm = MOD[m:lower()]
      if not mm then return nil end
      table.insert(mods, mm)
    end
    local name = NAMED[base:lower()] or base:match("^F%d%d?$")
    if not name then
      if vim.fn.strchars(base) ~= 1 then return nil end -- a word, not a key
      if #mods > 0 then base = base:lower() end
    end
    if #mods == 0 and not name then
      table.insert(out, base)
    else
      table.insert(out, "<" .. table.concat(mods, "-") .. (#mods > 0 and "-" or "") .. (name or base) .. ">")
    end
  end
  return #out > 0 and table.concat(out) or nil
end

-- the first `key` of the row that is mapped in that window (normal mode)
local function runnable(item, win)
  for span in (item.raw_key or ""):gmatch("`([^`]+)`") do
    local lhs = to_lhs(span)
    if lhs then
      local found = vim.api.nvim_win_call(win, function() return vim.fn.maparg(lhs, "n") ~= "" end)
      if found then return lhs, span end
    end
  end
end

local function valid_origin()
  if origin_win and vim.api.nvim_win_is_valid(origin_win) then return origin_win end
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_config(w).relative == "" then return w end
  end
end

-- returns false (nothing run) when the row isn't a shortcut that works there
local function run(item)
  local win = valid_origin()
  local lhs, span = nil, nil
  if win then lhs, span = runnable(item, win) end
  if not lhs then
    vim.notify(("Can't run \"%s\" from here (it works in a panel, with the mouse, or in another mode).\nPress o / Ctrl+O to read about it in the handbook.")
      :format(item.key), vim.log.levels.WARN, { title = "Shortcuts" })
    return false
  end
  vim.schedule(function()
    if vim.api.nvim_win_is_valid(win) then vim.api.nvim_set_current_win(win) end
    vim.notify("Running " .. span .. "  (" .. item.desc:sub(1, 60) .. ")", vim.log.levels.INFO, { title = "Shortcuts" })
    vim.api.nvim_feedkeys(vim.keycode(lhs), "m", false)
  end)
  return true
end

local HINT = " Enter runs the selected command · o / Ctrl+O opens it in the handbook "

---------------------------------------------------------------- search (/) ----

local function format(item)
  local width = 24
  local cat = vim.fn.strcharpart(item.category, 0, width - 1)
  return {
    { cat .. string.rep(" ", width - vim.fn.strdisplaywidth(cat)), "Title" },
    { item.key .. "  ", "Special" },
    { item.desc, "Normal" },
  }
end

function M.search()
  local cur = vim.api.nvim_get_current_win()
  if vim.api.nvim_win_get_config(cur).relative == "" then origin_win = cur end
  Snacks.picker.pick({
    title = "Search all shortcuts",
    items = parse(),
    format = format,
    preview = "file",
    sort = { fields = { "idx" } }, -- keep the doc's order, so categories stay grouped
    matcher = { fuzzy = false },
    layout = {
      preset = "vertical",
      layout = { width = 0.9, height = 0.92, footer = { { HINT, "DiagnosticError" } }, footer_pos = "center" },
    },
    confirm = function(picker, item)
      if not item then return end
      local win = valid_origin()
      if win and runnable(item, win) then
        picker:close()
        run(item)
      else
        run(item) -- explains why not; the search stays open
      end
    end,
    actions = {
      open_handbook = function(picker, item)
        picker:close()
        if item then open_doc(item.pos[1]) end
      end,
    },
    win = {
      input = { keys = { ["<C-o>"] = { "open_handbook", mode = { "i", "n" } } } },
      list = { keys = { ["<C-o>"] = "open_handbook", ["o"] = "open_handbook" } },
    },
  })
end

------------------------------------------------------------------ tabs ----

local function build_tabs()
  local tabs, by_name = {}, {}
  for _, item in ipairs(parse()) do
    local tab = by_name[item.section]
    if not tab then
      tab = { name = SHORT[item.section] or item.section, items = {} }
      by_name[item.section] = tab
      table.insert(tabs, tab)
    end
    table.insert(tab.items, item)
  end
  return tabs
end

local ui -- { tabs, header_win, header_buf, body_win, body_buf, hit, rows }

local function close()
  if not ui then return end
  local u = ui
  ui = nil
  for _, win in ipairs({ u.body_win, u.header_win }) do
    if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
  end
end

local function set_lines(buf, lines)
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
end

local function hl(buf, row, col, end_col, group)
  vim.api.nvim_buf_set_extmark(buf, ns, row, col, { end_col = end_col, hl_group = group })
end

-- tab bar, wrapped over as many lines as needed; records where each tab is for mouse clicks
local function draw_header()
  local width = vim.api.nvim_win_get_width(ui.header_win)
  local lines, marks, hit = { "" }, {}, {}
  for i, tab in ipairs(ui.tabs) do
    local label = " " .. tab.name .. " "
    local line = lines[#lines]
    if line ~= "" and vim.fn.strdisplaywidth(line .. label) > width then
      table.insert(lines, "")
      line = ""
    end
    local start = #line
    lines[#lines] = line .. label .. " "
    local scol = vim.fn.strdisplaywidth(line)
    table.insert(marks, { #lines - 1, start, start + #label, i == state.tab })
    table.insert(hit, { row = #lines, from = scol + 1, to = scol + vim.fn.strdisplaywidth(label), tab = i })
  end
  local hint = " Tab/l next · S-Tab/h previous · / search all · Enter run · o open in handbook · q close"
  table.insert(lines, hint)
  set_lines(ui.header_buf, lines)
  for _, m in ipairs(marks) do
    hl(ui.header_buf, m[1], m[2], m[3], m[4] and "TabLineSel" or "TabLine")
  end
  hl(ui.header_buf, #lines - 1, 0, #hint, "Comment")
  ui.hit = hit
  local cfg = vim.api.nvim_win_get_config(ui.header_win)
  if cfg.height ~= #lines then
    vim.api.nvim_win_set_height(ui.header_win, #lines)
    return true -- height changed: caller re-lays out the body
  end
end

local function draw_body()
  local tab = ui.tabs[state.tab]
  local keyw = 0
  for _, item in ipairs(tab.items) do keyw = math.max(keyw, vim.fn.strdisplaywidth(item.key)) end
  keyw = math.min(keyw, 26) -- longer keys get their description on the next line

  local lines, rows, marks, last_heading, first_row = {}, {}, {}, nil, nil
  local items = {} -- buffer row -> the shortcut on it
  for _, item in ipairs(tab.items) do
    if item.heading ~= last_heading then
      last_heading = item.heading
      if item.heading ~= "" then
        if #lines > 0 then table.insert(lines, "") end
        table.insert(lines, "▍ " .. item.heading)
        rows[#lines] = item.pos[1]
        table.insert(marks, { #lines - 1, 0, #lines[#lines], "Title" })
      end
    end
    local kw = vim.fn.strdisplaywidth(item.key)
    table.insert(lines, "  " .. item.key)
    rows[#lines] = item.pos[1]
    items[#lines] = item
    first_row = first_row or #lines
    table.insert(marks, { #lines - 1, 2, 2 + #item.key, "Special" })
    if kw > keyw then
      table.insert(lines, string.rep(" ", keyw + 5) .. item.desc)
      rows[#lines] = item.pos[1]
      items[#lines] = item
    else
      lines[#lines] = lines[#lines] .. string.rep(" ", keyw - kw + 3) .. item.desc
    end
  end
  set_lines(ui.body_buf, lines)
  for _, m in ipairs(marks) do hl(ui.body_buf, m[1], m[2], m[3], m[4]) end
  ui.rows, ui.items = rows, items
  -- wrapped descriptions line up under the description column
  vim.wo[ui.body_win].breakindentopt = "shift:" .. (keyw + 5)
  vim.api.nvim_win_set_cursor(ui.body_win, { first_row or 1, 0 })
  vim.fn.winrestview({ topline = 1 })
  vim.api.nvim_win_set_config(ui.body_win, {
    title = " " .. tab.name .. "  (" .. #tab.items .. ") ",
    title_pos = "center",
    footer = { { HINT, "DiagnosticError" } }, -- always visible, in red
    footer_pos = "center",
  })
end

local function layout()
  local width = math.floor(vim.o.columns * 0.9)
  local height = math.floor((vim.o.lines - vim.o.cmdheight) * 0.88)
  local col = math.floor((vim.o.columns - width) / 2)
  local row = math.floor((vim.o.lines - vim.o.cmdheight - height) / 2)
  local header_h = vim.api.nvim_win_get_height(ui.header_win)
  vim.api.nvim_win_set_config(ui.header_win, {
    relative = "editor", row = row, col = col, width = width - 2, height = header_h,
  })
  vim.api.nvim_win_set_config(ui.body_win, {
    relative = "editor", row = row + header_h + 2, col = col, width = width - 2,
    height = math.max(height - header_h - 4, 3),
  })
end

local function show_tab(i)
  state.tab = ((i - 1) % #ui.tabs) + 1
  if draw_header() then layout() end
  draw_body()
end

local function open_current()
  local lnum = ui.rows[vim.api.nvim_win_get_cursor(ui.body_win)[1]]
  if not lnum then return end
  close()
  open_doc(lnum)
end

local function run_current()
  local item = ui.items[vim.api.nvim_win_get_cursor(ui.body_win)[1]]
  if not item then return end
  local win = valid_origin()
  if win and runnable(item, win) then
    close()
    run(item)
  else
    run(item) -- explains why not; the panel stays open
  end
end

local function click()
  local pos = vim.fn.getmousepos()
  if pos.winid == ui.header_win then
    for _, h in ipairs(ui.hit) do
      if pos.line == h.row and pos.wincol >= h.from and pos.wincol <= h.to then return show_tab(h.tab) end
    end
  elseif pos.winid == ui.body_win and pos.line > 0 then
    vim.api.nvim_win_set_cursor(ui.body_win, { pos.line, 0 })
  end
end

local function map_keys(buf)
  local function map(lhs, fn, desc)
    vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true, desc = desc })
  end
  local next_tab = function() show_tab(state.tab + 1) end
  local prev_tab = function() show_tab(state.tab - 1) end
  for _, k in ipairs({ "<Tab>", "l", "<Right>", "gt" }) do map(k, next_tab, "Next tab") end
  for _, k in ipairs({ "<S-Tab>", "h", "<Left>", "gT" }) do map(k, prev_tab, "Previous tab") end
  map("/", function() close() M.search() end, "Search all shortcuts")
  map("<CR>", run_current, "Run the selected command")
  map("<2-LeftMouse>", function() click() run_current() end, "Run the selected command")
  map("o", open_current, "Open in the handbook")
  map("<C-o>", open_current, "Open in the handbook")
  map("<LeftMouse>", click, "Select")
  for _, k in ipairs({ "q", "<Esc>" }) do map(k, close, "Close") end
end

function M.open()
  local cur = vim.api.nvim_get_current_win()
  if vim.api.nvim_win_get_config(cur).relative == "" then origin_win = cur end
  close()
  local tabs = build_tabs()
  if #tabs == 0 then return vim.notify("No shortcuts found in " .. DOC, vim.log.levels.WARN) end
  if not state.tab or state.tab > #tabs then
    state.tab = 1
    for i, t in ipairs(tabs) do
      if t.name == "Essentials" then state.tab = i end
    end
  end

  ui = { tabs = tabs }
  ui.header_buf = vim.api.nvim_create_buf(false, true)
  ui.body_buf = vim.api.nvim_create_buf(false, true)
  local base = { relative = "editor", row = 1, col = 1, width = 40, height = 1, style = "minimal", border = "rounded" }
  ui.header_win = vim.api.nvim_open_win(ui.header_buf, false, vim.tbl_extend("force", base, {
    title = " Shortcuts ", title_pos = "center", zindex = 60, -- focusable, or mouse clicks miss it
  }))
  ui.body_win = vim.api.nvim_open_win(ui.body_buf, true, vim.tbl_extend("force", base, { zindex = 60 }))
  layout() -- full width first, so the tab bar wraps correctly
  for _, b in ipairs({ ui.header_buf, ui.body_buf }) do
    vim.bo[b].bufhidden = "wipe"
    vim.bo[b].filetype = "keymap_help"
  end
  local wo = vim.wo[ui.body_win]
  wo.wrap, wo.linebreak, wo.breakindent, wo.cursorline = true, true, true, true
  wo.winhighlight = "NormalFloat:Normal,CursorLine:Visual"
  vim.wo[ui.header_win].winhighlight = "NormalFloat:Normal"
  vim.b[ui.body_buf].snacks_scroll = false

  map_keys(ui.body_buf)
  show_tab(state.tab)

  local group = vim.api.nvim_create_augroup("keymap_help", { clear = true })
  vim.api.nvim_create_autocmd("WinLeave", {
    group = group, buffer = ui.body_buf, callback = function()
      vim.schedule(function()
        if ui and vim.api.nvim_get_current_win() ~= ui.header_win and vim.api.nvim_get_current_win() ~= ui.body_win then
          close()
        end
      end)
    end,
  })
  vim.api.nvim_create_autocmd("WinEnter", {
    group = group, buffer = ui.header_buf, callback = function()
      if ui then vim.api.nvim_set_current_win(ui.body_win) end
    end,
  })
  vim.api.nvim_create_autocmd("VimResized", {
    group = group, callback = function()
      if ui then draw_header() layout() draw_body() end
    end,
  })
end

return M
