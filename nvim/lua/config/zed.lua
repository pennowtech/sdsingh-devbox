-- Reuse a project's Zed config inside Neovim:
--   * .zed/tasks.json                         -> overseer tasks named "zed: <label>"
--   * .zed/keymap.json | keymap.example.json  -> normal-mode keymaps
-- Loaded from lua/plugins/tasks.lua. Re-applied on :cd (DirChanged).
local M = {}

local function root(dir)
  local found = vim.fs.find(".zed", { upward = true, type = "directory", path = dir or vim.fn.getcwd() })[1]
  return found and vim.fs.dirname(found) or nil
end

-- once a project has .sdsingh/tasks.json (usually imported from .zed), it replaces .zed's tasks
local function replaced(r)
  return r and vim.uv.fs_stat(r .. "/.sdsingh/tasks.json") ~= nil
end

local function read_json(path)
  if vim.fn.filereadable(path) == 0 then
    return nil
  end
  -- overseer's decoder tolerates // comments and trailing commas (Zed allows both)
  local ok, data = pcall(require("overseer.files").load_json_file, path)
  if not ok then
    vim.notify("zed: failed to parse " .. path .. "\n" .. tostring(data), vim.log.levels.WARN)
    return nil
  end
  return data
end

-- ── Tasks ────────────────────────────────────────────────────────────────
M.PREFIX = "zed: "

---@type overseer.TemplateFileProvider
M.provider = {
  name = "zed",
  cache_key = function(opts)
    local r = root(opts.dir)
    return r and (r .. "/.zed/tasks.json") or nil
  end,
  generator = function(opts)
    local r = root(opts.dir)
    if replaced(r) then
      return "Replaced by .sdsingh/tasks.json"
    end
    local tasks = r and read_json(r .. "/.zed/tasks.json")
    if not tasks then
      return "No .zed/tasks.json"
    end
    local ret = {}
    for _, t in ipairs(tasks) do
      if t.label and t.command then
        local cmd = t.command
        if t.args and #t.args > 0 then
          cmd = cmd .. " " .. table.concat(t.args, " ")
        end
        table.insert(ret, {
          name = M.PREFIX .. t.label,
          desc = ".zed/tasks.json",
          builder = function()
            return {
              name = t.label, -- shown in the task list instead of the command
              cmd = require("config.platform").shell_cmd(cmd),
              cwd = t.cwd and t.cwd:gsub("%$ZED_WORKTREE_ROOT", r) or r,
              env = vim.tbl_extend("force", { ZED_WORKTREE_ROOT = r }, t.env or {}),
              components = { "default" },
            }
          end,
        })
      end
    end
    return ret
  end,
}

-- ── Stop tasks when Neovim exits ───────────────────────────────────────
-- Tasks started from Neovim belong to it: on :qa (or Space q q) they're all
-- stopped explicitly (SIGTERM to the task's process group, e.g. QEMU).
-- If Neovim crashes, the tasks lose their terminal and get SIGHUP, so they end too.
function M.stop_all_tasks()
  local ok, overseer = pcall(require, "overseer")
  if not ok then return end
  for _, task in ipairs(overseer.list_tasks({ status = { "RUNNING" } })) do
    pcall(function() task:stop() end)
  end
end

-- ── Keymap ───────────────────────────────────────────────────────────────
local named = {
  enter = "CR", escape = "Esc", tab = "Tab", backspace = "BS", delete = "Del",
  space = "Space", up = "Up", down = "Down", left = "Left", right = "Right",
  home = "Home", ["end"] = "End", pageup = "PageUp", pagedown = "PageDown",
}
local mods = { ctrl = "C", alt = "M", shift = "S", cmd = "D", super = "D", fn = nil }

--- "alt-r s c" -> "<M-r>sc",  "ctrl-shift-f" -> "<C-S-f>"
function M.translate(zed_key)
  local out = {}
  for token in zed_key:gmatch("%S+") do
    local parts = vim.split(token, "-", { plain = true })
    local key = table.remove(parts)
    if key == "" then key = "-" end -- e.g. "ctrl--"
    local m = {}
    for _, p in ipairs(parts) do
      if mods[p] then table.insert(m, mods[p]) end
    end
    local k = named[key] or (key:match("^f%d+$") and key:upper()) or key
    if #m > 0 or named[key] or k:match("^F%d+$") then
      table.insert(out, "<" .. table.concat(m, "-") .. (#m > 0 and "-" or "") .. k .. ">")
    else
      table.insert(out, k)
    end
  end
  return table.concat(out)
end

local function run(name)
  return function()
    require("overseer").run_task({ name = name }, function(task, err)
      if err then
        vim.notify(err, vim.log.levels.ERROR)
      elseif task then
        require("overseer").open({ enter = false })
      end
    end)
  end
end

function M.restart_last()
  local tasks = require("overseer").list_tasks({ sort = require("overseer.task_list").sort_newest_first })
  if tasks[1] then
    require("overseer").run_action(tasks[1], "restart")
  else
    vim.notify("No task has been run yet", vim.log.levels.WARN)
  end
end

-- Zed action -> Neovim function. Extend as needed.
local actions = {
  ["task::Spawn"] = function(args)
    if args and args.task_name then
      return run(M.PREFIX .. args.task_name), args.task_name
    end
    return function() vim.cmd("OverseerRun") end, "Run task"
  end,
  ["task::Rerun"] = function() return M.restart_last, "Rerun last task" end,
  ["workspace::Save"] = function() return "<cmd>w<cr>", "Save" end,
  ["file_finder::Toggle"] = function() return function() Snacks.picker.files() end, "Find files" end,
  ["pane::DeploySearch"] = function() return function() Snacks.picker.grep() end, "Search in project" end,
  ["editor::GoToDefinition"] = function() return function() Snacks.picker.lsp_definitions() end, "Go to definition" end,
  ["editor::FindAllReferences"] = function() return function() Snacks.picker.lsp_references() end, "References" end,
  ["editor::Rename"] = function() return ":IncRename ", "Rename" end,
  ["editor::Format"] = function() return function() LazyVim.format({ force = true }) end, "Format" end,
  ["terminal_panel::ToggleFocus"] = function() return function() Snacks.terminal() end, "Terminal" end,
}

local applied = {} ---@type string[]

function M.apply_keymap()
  for _, lhs in ipairs(applied) do
    pcall(vim.keymap.del, "n", lhs)
  end
  applied = {}
  local r = root()
  if not r then return end
  local data = read_json(r .. "/.zed/keymap.json") or read_json(r .. "/.zed/keymap.example.json")
  if type(data) ~= "table" then return end
  local count, skipped = 0, 0
  for _, block in ipairs(data) do
    local ctx = block.context or "Workspace"
    if not ctx:find("insert") and type(block.bindings) == "table" then
      for key, action in pairs(block.bindings) do
        local name, args = action, nil
        if type(action) == "table" then name, args = action[1], action[2] end
        local factory = type(name) == "string" and actions[name]
        -- task keys come from .sdsingh/tasks.json when it exists
        if name == "task::Spawn" and replaced(r) then factory = nil end
        if factory then
          local rhs, desc = factory(args)
          local lhs = M.translate(key)
          vim.keymap.set("n", lhs, rhs, { desc = "[zed] " .. (desc or name) })
          table.insert(applied, lhs)
          count = count + 1
        else
          skipped = skipped + 1
        end
      end
    end
  end
  if count > 0 then
    vim.g.zed_keymap_info = string.format("%d Zed keymaps loaded from %s (%d unsupported actions skipped)", count, r, skipped)
  end
end

function M.setup()
  require("overseer").register_template(M.provider)
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = vim.api.nvim_create_augroup("stop_tasks_on_exit", { clear = true }),
    callback = M.stop_all_tasks,
  })
  M.apply_keymap()
  vim.api.nvim_create_autocmd("DirChanged", {
    group = vim.api.nvim_create_augroup("zed_project", { clear = true }),
    callback = function() M.apply_keymap() end,
  })
  vim.api.nvim_create_user_command("ZedInfo", function()
    print(vim.g.zed_keymap_info or "No .zed keymap in this project")
  end, {})
end

return M
