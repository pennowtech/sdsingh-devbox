-- Per-project environment, like direnv: when Neovim starts in (or :cd's into) a git
-- project that has an environment file at its root (settings env.files, default
-- `.sdsingh/env.sh`, then `.envrc`), that file is sourced with bash and the
-- resulting variables are applied to Neovim. Everything started from Neovim inherits
-- them: lazygit (so commit hooks find their tools), terminals, tasks.
-- Leaving the project restores the previous values.  :ProjectEnv shows / reloads.
local M = {}

local function candidates() return require("config.settings").get("env.files") or { ".envrc" } end
local state = { root = nil, saved = {}, file = nil } -- saved = original values of the variables we changed

local function git_root(dir)
  local out = vim.fn.systemlist({ "git", "-C", dir, "rev-parse", "--show-toplevel" })
  return vim.v.shell_error == 0 and out[1] or nil
end

local function restore()
  for k, v in pairs(state.saved) do
    vim.env[k] = v ~= vim.NIL and v or nil
  end
  state.saved, state.root = {}, nil
end

local function load(root, quiet, file)
  local bash = require("config.platform").bash()
  if not bash then -- .envrc files are bash; on Windows that needs Git Bash
    vim.notify("Can't load " .. vim.fn.fnamemodify(file, ":t") .. ": it needs bash (on Windows: Git for Windows)",
      vim.log.levels.WARN, { title = "Project environment" })
    return
  end
  local res = vim.system({ bash, "-c", 'set -a; source "$1" >/dev/null 2>&1; status=$?; env -0; exit $status', "bash", file },
    { cwd = root, text = true }):wait()
  if res.code ~= 0 then
    vim.notify(vim.fn.fnamemodify(file, ":t") .. " failed (exit " .. res.code .. "):\n" .. file, vim.log.levels.ERROR, { title = "Project environment" })
  end
  local changed = 0
  for entry in (res.stdout or ""):gmatch("([^%z]+)") do
    local k, v = entry:match("^([%w_]+)=(.*)$")
    -- skip bash's own bookkeeping variables
    if k and k ~= "_" and k ~= "SHLVL" and k ~= "PWD" and k ~= "OLDPWD" and vim.env[k] ~= v then
      if state.saved[k] == nil then state.saved[k] = vim.env[k] or vim.NIL end
      vim.env[k] = v
      changed = changed + 1
    end
  end
  state.root, state.file = root, file
  if not quiet then
    vim.notify(("Loaded %s (%d variables) for %s"):format(file:sub(#root + 2), changed, vim.fn.fnamemodify(root, ":t")),
      vim.log.levels.INFO, { title = "Project environment" })
  end
end

local function find_in(dir)
  for _, name in ipairs(candidates()) do
    if vim.uv.fs_stat(dir .. "/" .. name) then return dir .. "/" .. name end
  end
end

--- the environment file for a project; a git worktree without its own uses the main checkout's
function M.find(root)
  local file = find_in(root)
  if file then return file end
  local common = vim.fn.systemlist({ "git", "-C", root, "rev-parse", "--path-format=absolute", "--git-common-dir" })[1]
  local main = vim.v.shell_error == 0 and common and vim.fn.fnamemodify(common, ":h") or nil
  if main and main ~= root then return find_in(main) end
end

---@return { root: string?, file: string?, loaded: boolean, vars: string[] }
function M.status()
  local root = git_root(vim.fn.getcwd())
  local vars = vim.tbl_keys(state.saved)
  table.sort(vars)
  return { root = root, file = root and M.find(root), loaded = state.root ~= nil and state.root == root, vars = vars }
end

function M.refresh(opts)
  opts = opts or {}
  local root = git_root(vim.fn.getcwd())
  if root == state.root and not opts.force then return end
  restore()
  local file = root and M.find(root)
  if file then
    load(vim.fn.fnamemodify(file, ":h"):gsub("/%.sdsingh$", ""), opts.quiet, file)
    state.root = root
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("project_env", { clear = true })
  vim.api.nvim_create_autocmd("DirChanged", { group = group, callback = function() M.refresh() end })
  vim.api.nvim_create_user_command("ProjectEnv", function(cmd)
    if cmd.args == "reload" then return M.refresh({ force = true }) end
    if not state.root then
      return vim.notify("No environment file (" .. table.concat(candidates(), ", ") .. ") loaded for " .. vim.fn.getcwd(), vim.log.levels.INFO, { title = "Project environment" })
    end
    local keys = vim.tbl_keys(state.saved)
    table.sort(keys)
    local lines = { "From " .. (state.file or state.root) .. ":" }
    for _, k in ipairs(keys) do table.insert(lines, "  " .. k .. "=" .. (vim.env[k] or "")) end
    vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "Project environment" })
  end, { nargs = "?", complete = function() return { "reload" } end, desc = "Show / reload the project's .envrc" })
  M.refresh({ quiet = true })
end

return M
