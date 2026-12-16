-- Copy file paths + right-click menus
--   Right-click in a file or in the explorer -> "Copy Path", "Copy Relative Path", "Rename File…", …
--   Right-click on a tab                     -> menu for that file (copy paths, reveal, close…)
--   Keys: Space f y  copy relative path   Space f Y  copy full path
local M = {}

--- Diff view (Space g v / g c / file history): the file under the cursor in its file list,
--- or the file being compared when in one of the diff panes.
local function diffview_file(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  if not (name:match("^diffview://") or vim.bo[buf].filetype:match("^Diffview")) then return end
  local ok, view = pcall(function() return require("diffview.lib").get_current_view() end)
  if not ok or not view then return end
  local entry = view.infer_cur_file and view:infer_cur_file(true)
  if not entry and view.panel then -- e.g. on a header row: use the file being shown
    local cur = view.panel.cur_file -- a field in the diff view, a method in file history
    if type(cur) == "function" then cur = cur(view.panel) end
    entry = cur or (view.panel.cur_item and view.panel.cur_item[2])
  end
  if entry and entry.absolute_path then return entry.absolute_path end
  -- a folder row in the file list
  if entry and entry.path and view.adapter then return view.adapter.ctx.toplevel .. "/" .. entry.path end
  return view.adapter and view.adapter.ctx.toplevel or nil
end

--- File the user means: the item under the cursor in the explorer or diff view, else the current buffer.
local function target_file(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  local in_diff = diffview_file(buf)
  if in_diff then return in_diff end
  if vim.bo[buf].filetype == "sdsingh_scm" then return require("config.scm").current_path() end
  if vim.bo[buf].filetype == "snacks_picker_list" then
    for _, p in ipairs(Snacks.picker.get({ source = "explorer" })) do
      local item = p:current()
      if item and item.file then return item.file end
    end
  end
  local name = vim.api.nvim_buf_get_name(buf)
  return name ~= "" and name or nil
end

local function project_root()
  local ok, root = pcall(LazyVim.root)
  return ok and root or vim.fn.getcwd()
end

local function copy(text, what)
  vim.fn.setreg("+", text)
  vim.fn.setreg('"', text)
  require("config.platform").copy_to_windows(text) -- WSL: make sure Windows gets it too
  vim.notify(what .. ":\n" .. text, vim.log.levels.INFO, { title = "Copied" })
end

function M.copy_path(kind, buf)
  local file = target_file(buf)
  if not file then return vim.notify("No file here", vim.log.levels.WARN) end
  file = vim.fn.fnamemodify(file, ":p"):gsub("/$", "")
  if kind == "full" then
    copy(file, "Full path")
  elseif kind == "relative" then
    local root = project_root()
    local rel = file:sub(1, #root + 1) == root .. "/" and file:sub(#root + 2) or vim.fn.fnamemodify(file, ":.")
    copy(rel, "Relative path")
  elseif kind == "name" then
    copy(vim.fn.fnamemodify(file, ":t"), "File name")
  elseif kind == "dir" then
    copy(vim.fn.fnamemodify(file, ":h"), "Folder path")
  elseif kind == "windows" then
    local win = require("config.platform").windows_path(file)
    if not win then return vim.notify("No Windows path here (not on Windows / WSL)", vim.log.levels.INFO) end
    copy(win, "Windows path")
  end
end

--- Rename the file (or folder) under the cursor / mouse: in the explorer the clicked item,
--- elsewhere the current file. Open buffers follow the new name (and the language server is
--- told, so imports can be updated).
function M.rename(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  if vim.bo[buf].filetype == "snacks_picker_list" then
    for _, p in ipairs(Snacks.picker.get({ source = "explorer" })) do
      local item = p:current()
      if item and item.file then return p:action("explorer_rename") end
    end
    return vim.notify("No file here", vim.log.levels.WARN)
  end
  local file = target_file(buf)
  if not file or not vim.uv.fs_stat(file) then return vim.notify("No file here", vim.log.levels.WARN) end
  Snacks.rename.rename_file({ from = file })
end

local function append_line(file, line)
  local existing = vim.uv.fs_stat(file) and vim.fn.readfile(file) or {}
  for _, l in ipairs(existing) do
    if vim.trim(l) == line then return false end
  end
  table.insert(existing, line)
  vim.fn.mkdir(vim.fn.fnamemodify(file, ":h"), "p")
  vim.fn.writefile(existing, file)
  return true
end

--- Add the file (or folder) under the cursor / mouse to .gitignore
function M.gitignore(buf)
  local file = target_file(buf)
  if not file then return vim.notify("No file here", vim.log.levels.WARN) end
  file = vim.fn.fnamemodify(file, ":p"):gsub("/$", "")
  local is_dir = vim.fn.isdirectory(file) == 1
  local dir = is_dir and file or vim.fn.fnamemodify(file, ":h")
  local root = vim.fn.systemlist({ "git", "-C", dir, "rev-parse", "--show-toplevel" })[1]
  if vim.v.shell_error ~= 0 or not root then return vim.notify("Not inside a git repository", vim.log.levels.WARN) end
  local rel = file:sub(#root + 2)
  local pattern = "/" .. rel .. (is_dir and "/" or "")
  local ext = not is_dir and vim.fn.fnamemodify(file, ":e") or ""

  local choices = {
    { label = "Ignore " .. pattern .. "   (.gitignore, shared with the team)", line = pattern, file = root .. "/.gitignore" },
  }
  if ext ~= "" then
    table.insert(choices, { label = "Ignore all *." .. ext .. " files   (.gitignore)", line = "*." .. ext, file = root .. "/.gitignore" })
  end
  table.insert(choices, { label = "Ignore " .. pattern .. " only on this machine   (.git/info/exclude)", line = pattern,
    file = vim.fn.systemlist({ "git", "-C", root, "rev-parse", "--git-path", "info/exclude" })[1] })

  vim.ui.select(choices, { prompt = "Add to .gitignore", format_item = function(c) return c.label end }, function(choice)
    if not choice then return end
    local target = choice.file:sub(1, 1) == "/" and choice.file or (root .. "/" .. choice.file)
    local added = append_line(target, choice.line)
    vim.notify((added and "Added " or "Already in ") .. choice.line .. (added and " to " or " ") .. target:sub(#root + 2),
      vim.log.levels.INFO, { title = "Git ignore" })
    pcall(function() require("diffview.actions").refresh_files() end)
    -- ignoring only affects untracked files: offer to stop tracking ones git already has
    local tracked = vim.fn.systemlist({ "git", "-C", root, "ls-files", "--", rel })
    if choice.line == pattern and #tracked > 0 then
      vim.ui.select({ "Stop tracking (git rm --cached, the file stays on disk)", "Keep tracking it" }, {
        prompt = rel .. " is already committed, so ignoring it has no effect until git stops tracking it",
      }, function(c)
        if c and c:match("^Stop") then
          vim.fn.system({ "git", "-C", root, "rm", "-r", "--cached", "--quiet", "--", rel })
          vim.notify("Stopped tracking " .. rel .. " (commit to make it final)", vim.log.levels.INFO, { title = "Git ignore" })
          pcall(function() require("diffview.actions").refresh_files() end)
        end
      end)
    end
  end)
end

--- Menu for a tab (bufferline right-click)
function M.tab_menu(bufnr)
  local items = {
    { "Copy relative path", function() M.copy_path("relative", bufnr) end },
    { "Copy full path", function() M.copy_path("full", bufnr) end },
    { "Copy file name", function() M.copy_path("name", bufnr) end },
    { "Copy Windows path", function() M.copy_path("windows", bufnr) end },
    { "Rename file", function() M.rename(bufnr) end },
    { "Reveal in explorer", function()
        vim.api.nvim_set_current_buf(bufnr)
        Snacks.explorer.reveal({ file = vim.api.nvim_buf_get_name(bufnr) })
      end },
    { "File history", function()
        vim.api.nvim_set_current_buf(bufnr)
        vim.cmd("DiffviewFileHistory %")
      end },
    { "Pin / unpin", function() vim.cmd("BufferLineTogglePin") end },
    { "Close", function() Snacks.bufdelete(bufnr) end },
    { "Close others", function() Snacks.bufdelete.other() end },
  }
  vim.ui.select(items, {
    prompt = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":t"),
    format_item = function(i) return i[1] end,
  }, function(choice) if choice then choice[2]() end end)
end

_G.FileMenu = M

local function popup_menu()
  -- Neovim's built-in right-click menu ("PopUp"); right-click also moves the cursor
  -- to the clicked spot first (mousemodel=popup_setpos), so the explorer item under
  -- the mouse is the one that gets copied.
  vim.cmd([[
    silent! aunmenu PopUp.How-to\ disable\ mouse
    silent! aunmenu PopUp.-1-
    anoremenu PopUp.-files- <Nop>
    anoremenu PopUp.Copy\ Relative\ Path <Cmd>lua FileMenu.copy_path("relative")<CR>
    anoremenu PopUp.Copy\ Path <Cmd>lua FileMenu.copy_path("full")<CR>
    anoremenu PopUp.Copy\ File\ Name <Cmd>lua FileMenu.copy_path("name")<CR>
    anoremenu PopUp.Copy\ Windows\ Path <Cmd>lua FileMenu.copy_path("windows")<CR>
    anoremenu PopUp.Rename\ File\.\.\. <Cmd>lua FileMenu.rename()<CR>
    anoremenu PopUp.Add\ to\ \.gitignore <Cmd>lua FileMenu.gitignore()<CR>
    anoremenu PopUp.-defs- <Nop>
    anoremenu PopUp.Find\ References <Cmd>lua Snacks.picker.lsp_references()<CR>
    anoremenu PopUp.File\ History <Cmd>DiffviewFileHistory %<CR>
  ]])

  -- Panels with their own right-click menu (task panel, diff view file list, git graph) set a
  -- buffer-local <RightMouse>. That only fires when the panel is already the active window, so
  -- this global one looks at the window under the mouse: if it has its own menu, focus it and
  -- show that menu; otherwise Neovim's normal right-click (the menu above).
  vim.keymap.set("n", "<RightMouse>", function()
    local pos = vim.fn.getmousepos()
    if pos.winid ~= 0 and pos.winid ~= vim.api.nvim_get_current_win() and vim.api.nvim_win_is_valid(pos.winid) then
      local buf = vim.api.nvim_win_get_buf(pos.winid)
      for _, map in ipairs(vim.api.nvim_buf_get_keymap(buf, "n")) do
        if map.lhs == "<RightMouse>" then
          vim.api.nvim_set_current_win(pos.winid)
          if map.callback then return map.callback() end
          return vim.api.nvim_feedkeys(vim.keycode(map.rhs), "n", false)
        end
      end
    end
    vim.api.nvim_feedkeys(vim.keycode("<RightMouse>"), "n", false)
  end, { desc = "Right-click menu (the panel's own menu where it has one)" })
end

-- top level, not a plugin `init` (lazy.nvim keeps only one `init` per plugin)
vim.api.nvim_create_autocmd("User", { pattern = "VeryLazy", once = true, callback = popup_menu })

return {
  {
    "folke/snacks.nvim",
    keys = {
      { "<leader>fy", function() M.copy_path("relative") end, desc = "Copy relative path" },
      { "<leader>fY", function() M.copy_path("full") end, desc = "Copy full path" },
    },
  },
  {
    "akinsho/bufferline.nvim",
    opts = {
      options = {
        -- default was "close buffer" on right-click; show a menu instead
        right_mouse_command = function(n) M.tab_menu(n) end,
        middle_mouse_command = function(n) Snacks.bufdelete(n) end, -- middle-click closes, like VS Code
      },
    },
  },
}
