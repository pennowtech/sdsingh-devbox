-- Space Tab Tab: a new tab page keeps the side panels you had open (file explorer,
-- task panel, Source Control), like VS Code. Each tab page has its own copy; closing one leaves the others.
local M = {}

local wanted = { explorer = false, tasks = false, scm = false }

local function tab_filetypes(tab)
  local fts = {}
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
    fts[vim.bo[vim.api.nvim_win_get_buf(win)].filetype] = true
  end
  return fts
end

local function explorer_in(tab)
  for _, picker in ipairs(Snacks.picker.get({ source = "explorer" })) do
    local win = picker.list and picker.list.win and picker.list.win.win
    if win and vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_tabpage(win) == tab then return true end
  end
  return false
end

local function remember(tab)
  wanted.explorer = explorer_in(tab)
  wanted.tasks = tab_filetypes(tab).OverseerList == true
  wanted.scm = tab_filetypes(tab).sdsingh_scm == true
end

local function restore()
  local tab, win = vim.api.nvim_get_current_tabpage(), vim.api.nvim_get_current_win()
  local function back_to_editor()
    if vim.api.nvim_win_is_valid(win) then vim.api.nvim_set_current_win(win) end
  end
  if wanted.tasks and not tab_filetypes(tab).OverseerList then
    require("overseer").open({ enter = false })
  end
  if wanted.scm and not tab_filetypes(tab).sdsingh_scm then
    require("config.scm").show({ focus = false })
  end
  if wanted.explorer and not explorer_in(tab) then
    -- the explorer grabs focus once shown; hand it back to the editor
    Snacks.explorer({ on_show = function() vim.schedule(back_to_editor) end })
  end
  back_to_editor()
end

function M.new_tab()
  remember(vim.api.nvim_get_current_tabpage())
  vim.cmd("tabnew")
  vim.schedule(restore)
end

return M
