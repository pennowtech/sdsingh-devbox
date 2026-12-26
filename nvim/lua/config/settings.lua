-- Per-user settings, kept outside this config so the config itself can be shared as-is:
--   ~/.config/sdsingh/settings.json   (edit with the setup panel: Space P or :Setup)
-- Anything missing falls back to DEFAULTS below. JSON with // comments is fine.
local M = {}

M.dir = vim.fn.expand("~/.config/sdsingh")
M.file = M.dir .. "/settings.json"

M.DEFAULTS = {
  copilot = {
    host = "github.com", -- or your GitHub Enterprise host, e.g. "mycompany.ghe.com"
    -- false: Copilot (inline suggestions, next edits) starts only when you switch it on with
    -- Space a c, so it uses no memory (~300 MB per Neovim) when you don't use it
    autostart = false,
  },
  chat = {
    default = "copilot_acp", -- chat sidebar backend: copilot_acp | claude_code | codex
  },
  codex = {
    auth = "chatgpt", -- "chatgpt" (codex login) or "api-key" (OPENAI_API_KEY)
  },
  cpp = {
    -- compilers clangd may ask for their standard headers (clangd --query-driver);
    -- add your cross-compiler / SDK here, e.g. "~/.sdk*/**/*-g++"
    query_driver = { "/usr/bin/*g++*", "/usr/bin/*gcc*", "/usr/bin/clang*" },
  },
  env = {
    -- per-project environment files, first one found in the project root wins
    files = { ".sdsingh/env.sh", ".envrc" },
  },
}

--- Strip // and /* */ comments and trailing commas (outside strings), so JSONC decodes.
function M.strip_jsonc(text)
  local out, i, n = {}, 1, #text
  local in_string = false
  while i <= n do
    local c = text:sub(i, i)
    if in_string then
      table.insert(out, c)
      if c == "\\" then
        table.insert(out, text:sub(i + 1, i + 1))
        i = i + 1
      elseif c == '"' then
        in_string = false
      end
    elseif c == '"' then
      in_string = true
      table.insert(out, c)
    elseif text:sub(i, i + 1) == "//" then
      local nl = text:find("\n", i, true) or n + 1
      i = nl - 1
    elseif text:sub(i, i + 1) == "/*" then
      local close = text:find("*/", i + 2, true) or n - 1
      i = close + 1
    else
      table.insert(out, c)
    end
    i = i + 1
  end
  return (table.concat(out):gsub(",(%s*[%]}])", "%1"))
end

---@return table?, string? error
function M.read_json(path)
  local fd = io.open(path, "r")
  if not fd then return nil end
  local text = fd:read("*a")
  fd:close()
  local ok, data = pcall(vim.json.decode, M.strip_jsonc(text), { luanil = { object = true, array = true } })
  if not ok then return nil, tostring(data) end
  return data
end

local user ---@type table

function M.load()
  local data, err = M.read_json(M.file)
  if err then
    vim.schedule(function()
      vim.notify("Can't read " .. M.file .. ":\n" .. err, vim.log.levels.ERROR, { title = "Settings" })
    end)
  end
  user = data or {}
  return user
end

--- get("copilot.host") -> user value, else default
function M.get(path)
  if not user then M.load() end
  local function walk(t)
    for part in path:gmatch("[^.]+") do
      if type(t) ~= "table" then return nil end
      t = t[part]
    end
    return t
  end
  local v = walk(user)
  if v == nil then v = walk(M.DEFAULTS) end
  return vim.deepcopy(v)
end

--- set("copilot.host", "x") and save to settings.json
function M.set(path, value)
  if not user then M.load() end
  local parts = vim.split(path, ".", { plain = true })
  local t = user
  for i = 1, #parts - 1 do
    t[parts[i]] = type(t[parts[i]]) == "table" and t[parts[i]] or {}
    t = t[parts[i]]
  end
  t[parts[#parts]] = value
  M.save()
end

function M.save()
  vim.fn.mkdir(M.dir, "p")
  local json = vim.json.encode(user, { indent = "  ", sort_keys = true })
  vim.fn.writefile(vim.split(json, "\n"), M.file)
end

return M
