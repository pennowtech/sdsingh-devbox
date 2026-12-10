-- VS Code-style "Search in files" (Ctrl+Shift+F; with a selection: search for it):
--   Alt+C  match case            (title shows  Aa )
--   Alt+W  match whole word      (title shows  ab| )
--   Alt+R  regular expression    (title shows  .* )   off = plain text, like VS Code
--   Alt+F  files to include      e.g.  *.cpp, *.h   or   src/ui
--   Alt+E  files to exclude      e.g.  test, *.qml
--   Alt+H  hidden files   Alt+I  git-ignored files
-- The choices are remembered until Neovim quits (like VS Code's search panel).
-- Typing  foo -- <ripgrep options>  in the search box also still works.
local M = {}

local state = { case_sensitive = false, whole_word = false, regex = false, include = "", exclude = "" }

--- "*.cpp, src/ui" -> { "*.cpp", "**/src/ui/**" }   (a plain folder name means "inside that folder")
local function globs(text)
  local out = {}
  for part in (text or ""):gmatch("[^,]+") do
    part = vim.trim(part)
    if part ~= "" then
      if not part:find("[%*%?%[]") and not part:match("%.%w+$") then
        part = "**/" .. part:gsub("^%./", ""):gsub("/$", "") .. "/**"
      end
      out[#out + 1] = part
    end
  end
  return out
end

local function apply(picker)
  local o = picker.opts
  o.args = {}
  if o.case_sensitive then table.insert(o.args, "--case-sensitive") end
  if o.whole_word then table.insert(o.args, "--word-regexp") end
  o.glob = globs(state.include)
  o.exclude = globs(state.exclude)
  local where = {}
  if state.include ~= "" then where[#where + 1] = "in: " .. state.include end
  if state.exclude ~= "" then where[#where + 1] = "not: " .. state.exclude end
  picker.title = "Search" .. (#where > 0 and ("  " .. table.concat(where, "  ")) or "  (Alt+C case · W word · R regex · F include · E exclude)")
  for _, k in ipairs({ "case_sensitive", "whole_word", "regex" }) do state[k] = o[k] end
  picker.list:set_target()
  picker:find()
  picker:update_titles()
end

local function toggle(name)
  return function(picker)
    picker.opts[name] = not picker.opts[name]
    apply(picker)
  end
end

local function ask(key, prompt)
  return function(picker)
    vim.ui.input({ prompt = prompt, default = state[key] }, function(text)
      if text ~= nil then state[key] = vim.trim(text) end
      apply(picker)
      vim.schedule(function() picker:focus("input") end)
    end)
  end
end

local keys = {
  ["<a-c>"] = { "search_case", mode = { "i", "n" } },
  ["<a-w>"] = { "search_word", mode = { "i", "n" } },
  ["<a-r>"] = { "search_regex", mode = { "i", "n" } },
  ["<a-f>"] = { "search_include", mode = { "i", "n" } },
  ["<a-e>"] = { "search_exclude", mode = { "i", "n" } },
}

---@param opts? table extra snacks grep options (e.g. { search = "word" })
function M.open(opts)
  local picker = Snacks.picker.grep(vim.tbl_deep_extend("force", {
    case_sensitive = state.case_sensitive,
    whole_word = state.whole_word,
    regex = state.regex,
    toggles = {
      case_sensitive = "Aa",
      whole_word = "ab|",
      regex = { icon = ".*", value = true },
      follow = false,
    },
    actions = {
      search_case = toggle("case_sensitive"),
      search_word = toggle("whole_word"),
      search_regex = toggle("regex"),
      search_include = ask("include", "Files to include (e.g. *.cpp, *.h, src/ui): "),
      search_exclude = ask("exclude", "Files to exclude (e.g. test, *.qml): "),
    },
    win = { input = { keys = keys }, list = { keys = keys } },
  }, opts or {}))
  if picker then apply(picker) end
  return picker
end

--- Search for the visual selection (or the word under the cursor)
function M.open_selection()
  local text
  if vim.fn.mode():match("[vV]") then
    local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() })
    text = table.concat(lines, "\n")
    vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
  else
    text = vim.fn.expand("<cword>")
  end
  return M.open({ search = text })
end

return M
