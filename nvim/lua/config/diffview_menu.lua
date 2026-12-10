-- Right-click menu in the diff view's file list (Space g v, Space g c, …), like VS Code's
-- Source Control view: stage / unstage the file, stage / unstage all, discard changes,
-- open the file, copy its path, file history. `m` opens the same menu from the keyboard.
local M = {}

local function view()
  local ok, lib = pcall(require, "diffview.lib")
  return ok and lib.get_current_view() or nil
end

-- staging only makes sense when comparing your working files with the index (Space g v)
local function can_stage(v)
  local RevType = require("diffview.vcs.rev").RevType
  return v.left and v.right and v.left.type == RevType.STAGE and v.right.type == RevType.LOCAL
end

local function entry_under_cursor(v)
  return v.panel and v.panel.get_item_at_cursor and v.panel:get_item_at_cursor() or nil
end

local function action(name)
  return function() require("diffview.actions")[name]() end
end

M.actions = {
  toggle_stage = function()
    local v = view()
    if not v or not can_stage(v) then
      return vim.notify("Staging works in the uncommitted-changes view (Space g v)", vim.log.levels.WARN)
    end
    require("diffview.actions").toggle_stage_entry()
  end,
  stage_all = action("stage_all"),
  unstage_all = action("unstage_all"),
  discard = function()
    local v = view()
    local e = v and entry_under_cursor(v)
    if not e or not e.path then return end
    vim.ui.select({ "Discard changes", "Cancel" }, {
      prompt = "Discard all changes in " .. e.path .. "? This cannot be undone.",
    }, function(choice)
      if choice == "Discard changes" then require("diffview.actions").restore_entry() end
    end)
  end,
  open = action("goto_file_edit"),
  copy_relative = function() FileMenu.copy_path("relative") end,
  gitignore = function() FileMenu.gitignore() end,
  copy_full = function() FileMenu.copy_path("full") end,
  history = function()
    local v = view()
    local e = v and entry_under_cursor(v)
    if e and e.path then vim.cmd("DiffviewFileHistory " .. vim.fn.fnameescape(v.adapter.ctx.toplevel .. "/" .. e.path)) end
  end,
  refresh = action("refresh_files"),
}

local function item(label, name)
  vim.cmd(("anoremenu DiffviewMenu.%s <Cmd>lua require('config.diffview_menu').actions.%s()<CR>"):format(
    label:gsub(" ", "\\ "):gsub("%.", "\\."), name))
end

local function build_menu(v)
  pcall(vim.cmd, "aunmenu DiffviewMenu")
  local e = entry_under_cursor(v)
  local is_dir = e and type(e.collapsed) == "boolean"
  local what = is_dir and "Folder" or "File"
  if can_stage(v) then
    if e then
      item((e.kind == "staged" and "Unstage " or "Stage ") .. what, "toggle_stage")
    end
    item("Stage All Changes", "stage_all")
    item("Unstage All", "unstage_all")
    if e and not is_dir then item("Discard Changes in File", "discard") end
    vim.cmd("anoremenu DiffviewMenu.-1- <Nop>")
  end
  if e and not is_dir then
    item("Open File", "open")
    item("File History", "history")
  end
  if e then
    item("Add to .gitignore", "gitignore")
    item("Copy Relative Path", "copy_relative")
    item("Copy Path", "copy_full")
  end
  vim.cmd("anoremenu DiffviewMenu.-2- <Nop>")
  item("Refresh", "refresh")
end

function M.popup()
  local v = view()
  if not v then return end
  pcall(function() require("config.hover").close() end)
  build_menu(v)
  vim.cmd("popup DiffviewMenu")
end

-- right-click: move to the clicked row first, then show the menu
local function on_right_click()
  local pos = vim.fn.getmousepos()
  if pos.winid ~= 0 and pos.winid ~= vim.api.nvim_get_current_win() then
    vim.api.nvim_set_current_win(pos.winid)
  end
  if vim.bo.filetype ~= "DiffviewFiles" then return vim.cmd("popup PopUp") end
  if pos.line > 0 then pcall(vim.api.nvim_win_set_cursor, 0, { pos.line, 0 }) end
  M.popup()
end

function M.setup()
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("diffview_menu", { clear = true }),
    pattern = "DiffviewFiles",
    callback = function(ev)
      vim.keymap.set("n", "<RightMouse>", on_right_click, { buffer = ev.buf, desc = "Diff view menu" })
      vim.keymap.set("n", "m", M.popup, { buffer = ev.buf, desc = "Diff view menu" })
    end,
  })
end

return M
