-- Project tasks with shortcut keys: <project>/.sdsingh/tasks.json
-- Accepts Zed's or VS Code's task list as-is (copy-paste works), plus an optional "keys" per task.
-- Tasks appear in Ctrl+Shift+B / Space o o; each "keys" becomes a normal-mode shortcut.
-- Reloaded on :cd and whenever the file changes (saved here, or written by another editor or tool). The setup panel (Space P) creates / imports it.
local M = {}
local settings = require("config.settings")

M.DIR = ".sdsingh"
M.FILE = M.DIR .. "/tasks.json"

M.EXAMPLE = [[
// Project tasks for Neovim (sdsingh setup). Comments and trailing commas are allowed.
// Run them with Ctrl+Shift+B (or Space o o), or with their "keys".
// You can also paste a Zed tasks.json array or a VS Code tasks.json here as-is.
{
  "tasks": [
    {
      "label": "Build",                        // name in the task list (required)
      "command": "cmake --build build -j",     // shell command (required)
      "keys": "alt-r b"                        // optional shortcut: Zed style ("alt-r b", "ctrl-shift-b")
    },                                         //   or Neovim style ("<M-r>b", "<leader>pb")
    {
      "label": "Test",
      "command": "ctest",
      "args": ["--output-on-failure"],         // optional, added after the command
      "cwd": "${workspaceFolder}/build",       // optional, default: the project folder
      "keys": "alt-r t"
    },
    {
      "label": "Run current file",
      "command": "python3 ${file}",            // variables: see below
      "env": { "PYTHONUNBUFFERED": "1" },      // optional extra environment
      "keys": "<leader>pr"
    }
  ],
  // optional: names for key prefixes, shown in the key menu (press Alt+r and wait)
  "groups": { "alt-r": "tasks" },
  // optional: values asked for when a task runs, used as ${input:id} (like VS Code)
  "inputs": [
    { "id": "preset", "type": "pickString", "description": "CMake preset",
      "options": ["debug", "release"], "default": "debug" },
    { "id": "filter", "type": "promptString", "description": "Test filter", "default": "*" }
  ]
}
// Variables (VS Code / Zed names both work):
//   ${workspaceFolder} or $ZED_WORKTREE_ROOT    the project folder
//   ${file} ${fileBasename} ${fileDirname} ${relativeFile}   the current file
//   ${userHome}  ${env:NAME}
//   ${input:id}   asked for each run, see "inputs" (e.g. "ctest -R '${input:filter}'")
]]

local function project_root(dir)
  dir = dir or vim.fn.getcwd()
  local found = vim.fs.find(M.DIR, { upward = true, type = "directory", path = dir })[1]
  if found then return vim.fs.dirname(found) end
  local git = vim.fn.systemlist({ "git", "-C", dir, "rev-parse", "--show-toplevel" })
  return vim.v.shell_error == 0 and git[1] or dir
end
M.root = project_root

local function expand(text, root)
  if type(text) ~= "string" then return text end
  local file = vim.api.nvim_buf_get_name(0)
  local vars = {
    workspaceFolder = root,
    workspaceRoot = root,
    workspaceFolderBasename = vim.fn.fnamemodify(root, ":t"),
    ZED_WORKTREE_ROOT = root,
    file = file,
    fileBasename = vim.fn.fnamemodify(file, ":t"),
    fileDirname = vim.fn.fnamemodify(file, ":h"),
    relativeFile = file:sub(1, #root + 1) == root .. "/" and file:sub(#root + 2) or file,
    userHome = vim.env.HOME,
    cwd = vim.fn.getcwd(),
  }
  text = text:gsub("%${env:([%w_]+)}", function(name) return vim.env[name] or "" end)
  text = text:gsub("%${([%w_]+)}", function(name) return vars[name] end)
  text = text:gsub("%$ZED_WORKTREE_ROOT", root)
  return text
end
M.expand = expand

local function arg_value(a)
  return type(a) == "table" and (a.value or "") or tostring(a)
end

--- Zed array, VS Code {tasks=[…]} or ours -> list of { label, command, args, cwd, env, keys }
function M.normalize(data)
  local list = vim.islist(data) and data or (type(data) == "table" and data.tasks) or {}
  local out = {}
  for _, t in ipairs(list) do
    if type(t) == "table" and t.label and t.command then
      local opts = type(t.options) == "table" and t.options or {}
      table.insert(out, {
        label = t.label,
        command = t.command,
        args = t.args,
        cwd = t.cwd or opts.cwd,
        env = t.env or opts.env,
        keys = t.keys,
      })
    end
  end
  return out
end

---@return { root: string, file: string, exists: boolean, tasks: table[], error: string? }
function M.status(dir)
  local root = project_root(dir)
  local file = root .. "/" .. M.FILE
  local exists = vim.uv.fs_stat(file) ~= nil
  local data, err = nil, nil
  if exists then data, err = settings.read_json(file) end
  local obj = type(data) == "table" and not vim.islist(data) and data or {}
  local groups = type(obj.groups) == "table" and obj.groups or {}
  local inputs = {} -- id -> VS Code style input definition
  for _, i in ipairs(type(obj.inputs) == "table" and obj.inputs or {}) do
    if type(i) == "table" and i.id then inputs[i.id] = i end
  end
  return { root = root, file = file, exists = exists, tasks = data and M.normalize(data) or {}, groups = groups,
    inputs = inputs, error = err }
end

local function task_def(t, root, inputs)
  local cmd = expand(t.command, root)
  for _, a in ipairs(type(t.args) == "table" and t.args or {}) do
    cmd = cmd .. " " .. expand(arg_value(a), root)
  end
  local env = { ZED_WORKTREE_ROOT = root }
  for k, v in pairs(type(t.env) == "table" and t.env or {}) do env[k] = expand(tostring(v), root) end
  local cwd = t.cwd and expand(t.cwd, root) or root
  local def = {
    name = t.label,
    cmd = require("config.platform").shell_cmd(cmd),
    cwd = cwd,
    env = env,
    components = { "default" },
  }
  -- ${input:…}: asked for before every start (config/task_inputs.lua)
  local strings = { cmd, cwd }
  for _, v in pairs(env) do table.insert(strings, v) end
  local ids = require("config.task_inputs").used(strings)
  if #ids > 0 then
    table.insert(def.components, {
      "sdsingh_inputs", ids = ids, specs = inputs or {}, root = root, raw = { cmd = cmd, cwd = cwd, env = env },
    })
  end
  return def
end

function M.run(t, root, inputs)
  local task = require("overseer").new_task(task_def(t, root, inputs))
  task:start()
  require("overseer").open({ enter = false })
end

---@type overseer.TemplateFileProvider
M.provider = {
  name = "sdsingh",
  cache_key = function(opts) return project_root(opts.dir) .. "/" .. M.FILE end,
  generator = function(opts)
    local st = M.status(opts.dir)
    if not st.exists then return "No " .. M.FILE end
    if st.error then return M.FILE .. ": " .. st.error end
    local ret = {}
    for _, t in ipairs(st.tasks) do
      table.insert(ret, {
        name = t.label,
        desc = M.FILE .. (t.keys and ("  [" .. t.keys .. "]") or ""),
        builder = function() return task_def(t, st.root, st.inputs) end,
      })
    end
    return ret
  end,
}

--- "alt-r b" (Zed) -> "<M-r>b"; Neovim notation ("<M-r>b", "<leader>pb") is used as-is
function M.lhs(keys)
  if keys:find("<", 1, true) then return keys end
  return require("config.zed").translate(keys)
end

local applied = {} ---@type string[]

function M.apply_keys()
  for _, lhs in ipairs(applied) do pcall(vim.keymap.del, "n", lhs) end
  applied = {}
  local st = M.status()
  if st.error then
    vim.notify(M.FILE .. ": " .. st.error, vim.log.levels.ERROR, { title = "Project tasks" })
    return
  end
  for _, t in ipairs(st.tasks) do
    if type(t.keys) == "string" and t.keys ~= "" then
      local lhs = M.lhs(t.keys)
      vim.keymap.set("n", lhs, function()
        -- the file as it is now (it may have been edited outside Neovim since the keys were set)
        local now = M.status(st.root)
        for _, nt in ipairs(now.error and {} or now.tasks) do
          if nt.label == t.label then return M.run(nt, now.root, now.inputs) end
        end
        M.run(t, st.root, st.inputs)
      end, { desc = "[task] " .. t.label })
      table.insert(applied, lhs)
    end
  end
  local spec = {}
  for keys, name in pairs(st.groups) do
    if type(keys) == "string" and type(name) == "string" then table.insert(spec, { M.lhs(keys), group = name }) end
  end
  if #spec > 0 then pcall(function() require("which-key").add(spec) end) end
  pcall(function() require("overseer").clear_task_cache() end)
  M.watch(st.root)
end

-- reload when tasks.json changes on disk, also when another editor or tool writes it
-- (the folder is watched: editors often replace the file instead of writing into it)
local watcher, watched, pending
function M.watch(root)
  local dir = root .. "/" .. M.DIR
  if watched == dir then return end
  if watcher then watcher:stop() watcher:close() watcher = nil end
  watched = nil
  if not vim.uv.fs_stat(dir) then return end -- tried again on the next reload (e.g. after Space P creates it)
  watcher = vim.uv.new_fs_event()
  if not watcher then return end
  watched = dir
  watcher:start(dir, {}, function(err, name)
    if err or (name and name ~= "tasks.json") or pending then return end
    pending = true
    vim.defer_fn(function() -- one reload for a burst of change events
      pending = false
      if M.status(root).error then return end -- half-written: the next event reloads it
      if vim.uv.now() - (M.saved_at or 0) < 1500 then return end -- saved in Neovim: already reloaded
      local before = applied
      M.apply_keys()
      if #before > 0 or #applied > 0 then
        vim.notify("Reloaded " .. M.FILE .. " (changed on disk)", vim.log.levels.INFO, { title = "Project tasks" })
      end
    end, 300)
  end)
end

--- write the commented example to <project>/.sdsingh/tasks.json (never overwrites)
function M.create_example(root)
  root = root or project_root()
  local file = root .. "/" .. M.FILE
  if vim.uv.fs_stat(file) then return file, false end
  vim.fn.mkdir(root .. "/" .. M.DIR, "p")
  vim.fn.writefile(vim.split(M.EXAMPLE, "\n"), file)
  return file, true
end

--- tasks from .zed/tasks.json + .vscode/tasks.json, with keys from .zed/keymap*.json
---@param opts? { sources?: string[] }  default { "zed", "vscode" }
function M.collect_imports(root, opts)
  root = root or project_root()
  local sources = (opts and opts.sources) or { "zed", "vscode" }
  local tasks, seen = {}, {}
  local function add(list, source)
    for _, t in ipairs(M.normalize(list or {})) do
      if not seen[t.label] then
        seen[t.label] = true
        t.source = source
        table.insert(tasks, t)
      end
    end
  end
  if vim.tbl_contains(sources, "zed") then add(settings.read_json(root .. "/.zed/tasks.json"), "zed") end
  local vscode
  if vim.tbl_contains(sources, "vscode") then
    vscode = settings.read_json(root .. "/.vscode/tasks.json")
    add(vscode, "vscode")
  end
  -- VS Code's "inputs" (${input:…}) come along, so its tasks keep asking for their values
  tasks.inputs = type(vscode) == "table" and not vim.islist(vscode) and vscode.inputs or nil
  local keymap = settings.read_json(root .. "/.zed/keymap.json") or settings.read_json(root .. "/.zed/keymap.example.json")
  local by_label = {}
  for _, t in ipairs(tasks) do by_label[t.label] = t end
  for _, block in ipairs(type(keymap) == "table" and keymap or {}) do
    for key, action in pairs(type(block.bindings) == "table" and block.bindings or {}) do
      if type(action) == "table" and action[1] == "task::Spawn" and type(action[2]) == "table" then
        local t = by_label[action[2].task_name]
        if t and not t.keys then t.keys = key end
      end
    end
  end
  return tasks
end

-- one field per line, keys right under the label so they're easy to find and change
local function encode_task(t)
  local fields = { "label", "keys", "command", "args", "cwd", "env" }
  local parts = {}
  for _, f in ipairs(fields) do
    if t[f] ~= nil then table.insert(parts, ('      "%s": %s'):format(f, vim.json.encode(t[f]))) end
  end
  return "    {\n" .. table.concat(parts, ",\n") .. "\n    }"
end

--- write imported tasks to .sdsingh/tasks.json (keeps a backup of an existing file)
function M.write_import(root, tasks)
  local file = root .. "/" .. M.FILE
  vim.fn.mkdir(root .. "/" .. M.DIR, "p")
  if vim.uv.fs_stat(file) then vim.uv.fs_rename(file, file .. ".bak-" .. os.date("%Y%m%d-%H%M%S")) end
  local lines = {
    "// Imported on " .. os.date("%Y-%m-%d") .. ". Edit freely, then save: tasks and keys reload at once.",
    '// "keys": Zed style ("alt-r b") or Neovim style ("<leader>pb"). Format: Space P -> Task file format.',
    "{",
    '  "tasks": [',
  }
  for i, t in ipairs(tasks) do
    vim.list_extend(lines, vim.split(encode_task(t) .. (i < #tasks and "," or ""), "\n"))
  end
  if type(tasks.inputs) == "table" and #tasks.inputs > 0 then
    table.insert(lines, "  ],")
    table.insert(lines, '  "inputs": [')
    for i, input in ipairs(tasks.inputs) do
      table.insert(lines, "    " .. vim.json.encode(input) .. (i < #tasks.inputs and "," or ""))
    end
  end
  vim.list_extend(lines, { "  ]", "}" })
  vim.fn.writefile(lines, file)
  return file
end

function M.setup()
  require("overseer").register_template(M.provider)
  M.apply_keys()
  local group = vim.api.nvim_create_augroup("project_tasks", { clear = true })
  vim.api.nvim_create_autocmd("DirChanged", { group = group, callback = function() M.apply_keys() end })
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = group,
    pattern = "*/" .. M.FILE,
    callback = function()
      M.saved_at = vim.uv.now()
      M.apply_keys()
      vim.notify("Reloaded " .. M.FILE, vim.log.levels.INFO, { title = "Project tasks" })
    end,
  })
end

return M
