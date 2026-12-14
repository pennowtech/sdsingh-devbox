-- VS Code task inputs for .sdsingh/tasks.json: "${input:id}" in a task's command / args / cwd / env
-- is asked for each time the task starts (keys, Ctrl+Shift+B, Restart), one popup per input:
--   "inputs": [
--     { "id": "mode", "type": "pickString", "description": "Build mode",
--       "options": ["system", "user"], "default": "system" },
--     { "id": "filter", "type": "promptString", "description": "GTest filter", "default": "*" }
--   ]
-- pickString options can also be { "label": "…", "value": "…" }. promptString "password": true
-- hides what you type. The value used last (this Neovim session) is offered first; Esc cancels.
local M = {}

local last = {} -- [root .. "\0" .. id] = value used last time

--- ids of the ${input:…} used in these strings, in order of first appearance
function M.used(strings)
  local ids, seen = {}, {}
  for _, s in ipairs(strings) do
    if type(s) == "string" then
      for id in s:gmatch("%${input:([%w_%-]+)}") do
        if not seen[id] then seen[id] = true table.insert(ids, id) end
      end
    end
  end
  return ids
end

function M.substitute(text, values)
  if type(text) ~= "string" then return text end
  return (text:gsub("%${input:([%w_%-]+)}", function(id) return values[id] end))
end

local function option_value(o) return type(o) == "table" and tostring(o.value or "") or tostring(o) end
local function option_label(o)
  if type(o) == "table" then
    local v = tostring(o.value or "")
    return (o.label and o.label ~= v) and (o.label .. "  " .. v) or v
  end
  return tostring(o)
end

local function ask_one(spec, root, expand, done)
  local key = root .. "\0" .. spec.id
  local title = spec.description or spec.id
  local default = last[key]
  if default == nil and spec.default ~= nil then default = expand(tostring(spec.default)) end

  if spec.type == "pickString" then
    local options = vim.deepcopy(type(spec.options) == "table" and spec.options or {})
    if #options == 0 then return done(nil, ("input %q has no options"):format(spec.id)) end
    -- the last-used (or default) choice first, so Enter takes it
    for i, o in ipairs(options) do
      if default ~= nil and option_value(o) == default then
        table.remove(options, i)
        table.insert(options, 1, o)
        break
      end
    end
    vim.ui.select(options, {
      prompt = title,
      format_item = function(o)
        local label = option_label(o)
        if default ~= nil and option_value(o) == default then label = label .. (last[key] and "  (last used)" or "  (default)") end
        return label
      end,
    }, function(choice)
      if choice == nil then return done(nil) end
      last[key] = option_value(choice)
      done(last[key])
    end)
  elseif spec.type == "promptString" or spec.type == nil then
    if spec.password then
      local ok, value = pcall(vim.fn.inputsecret, title .. ": ")
      if not ok or value == "" then return done(nil) end
      return done(value) -- secrets aren't remembered
    end
    vim.ui.input({ prompt = title, default = default or "" }, function(value)
      if value == nil then return done(nil) end
      last[key] = value
      done(value)
    end)
  else
    done(nil, ("input %q: type %q isn't supported (pickString, promptString)"):format(spec.id, tostring(spec.type)))
  end
end

--- ask for each input in turn; cb(values) or cb(nil) when cancelled / broken
---@param ids string[] ids in the order to ask
---@param specs table<string, table> id -> input definition
---@param expand fun(s: string): string expands ${workspaceFolder} etc. in defaults
function M.ask(ids, specs, root, expand, cb)
  local values = {}
  local i = 0
  local function next_one()
    i = i + 1
    if i > #ids then return cb(values) end
    local spec = specs[ids[i]]
    if not spec then
      vim.notify(("Unknown ${input:%s}: add it to \"inputs\" in .sdsingh/tasks.json"):format(ids[i]),
        vim.log.levels.ERROR, { title = "Task inputs" })
      return cb(nil)
    end
    -- popups opened from inside a callback need the previous one to have closed first
    vim.schedule(function()
      ask_one(spec, root, expand, function(value, err)
        if err then vim.notify(err, vim.log.levels.ERROR, { title = "Task inputs" }) end
        if value == nil then return cb(nil) end
        values[spec.id] = value
        next_one()
      end)
    end)
  end
  next_one()
end

return M
