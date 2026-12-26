-- Setup panel (Space P or :Setup): everything a new user configures, in one place.
--   This project : .sdsingh/tasks.json (tasks + keys), import from .zed / .vscode,
--                  environment file (.sdsingh/env.sh or .envrc), keep .sdsingh out of git
--   AI           : Copilot host + sign-in, Claude Code token, Codex login, default chat
--   Editor       : theme, C/C++ compilers for clangd, env file names, tmux weather, the settings file
-- Per-user values go to ~/.config/sdsingh/settings.json (config/settings.lua), never into
-- this config, so the config can be shared. Secrets go to ~/.zshrc.local.
local M = {}
local settings = require("config.settings")
local ns = vim.api.nvim_create_namespace("setup_panel")
local ui ---@type { buf: integer, win: integer, rows: table<integer, table> }?

local ICON = { ok = "✓", warn = "!", missing = "✗", info = "·" }
local HL = { ok = "DiagnosticOk", warn = "DiagnosticWarn", missing = "DiagnosticError", info = "Comment" }

local function exists(path) return vim.uv.fs_stat(vim.fn.expand(path)) ~= nil end
local function short(path) return vim.fn.fnamemodify(path, ":~") end

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "Setup" })
end

local function in_terminal(cmd, title)
  Snacks.terminal.open(require("config.platform").shell_cmd_wait(cmd), {
    win = { position = "float", title = " " .. title .. " ", border = "rounded", width = 0.7, height = 0.6 },
    auto_close = true,
    interactive = true,
  })
end

local function close()
  if ui and vim.api.nvim_win_is_valid(ui.win) then vim.api.nvim_win_close(ui.win, true) end
  ui = nil
end

local function offer_restart(what)
  vim.ui.select({ "Restart Neovim now (:restart)", "Later" }, {
    prompt = what .. " takes effect after a restart",
  }, function(choice)
    if choice and choice:match("^Restart") then
      vim.cmd("silent! wall")
      vim.cmd("restart")
    end
  end)
end

local function edit(file)
  close()
  vim.cmd.edit(vim.fn.fnameescape(file))
end

---------------------------------------------------------------- items ----

local function project_items()
  local tasks = require("config.project_tasks")
  local env = require("config.project_env")
  local st = tasks.status()
  local items = {}

  local with_keys = #vim.tbl_filter(function(t) return t.keys end, st.tasks)
  table.insert(items, {
    label = "Tasks file",
    status = st.error and "missing" or st.exists and "ok" or "info",
    value = st.error and (tasks.FILE .. ": " .. st.error)
      or st.exists and ("%s · %d tasks, %d with keys"):format(tasks.FILE, #st.tasks, with_keys)
      or "none yet (" .. tasks.FILE .. ")",
    hint = "Tasks for Ctrl+Shift+B / Space o o, each with an optional shortcut key.",
    action_label = st.exists and "open" or "create from example",
    action = function()
      local file, created = tasks.create_example(st.root)
      if created then notify("Created " .. tasks.FILE .. " with examples; save it to load the tasks") end
      edit(file)
    end,
  })

  local imports = tasks.collect_imports(st.root)
  local zed = #vim.tbl_filter(function(t) return t.source == "zed" end, imports)
  table.insert(items, {
    label = "Import tasks",
    status = "info",
    value = #imports > 0 and ("%d from .zed, %d from .vscode (keys from .zed/keymap)"):format(zed, #imports - zed)
      or "no .zed/tasks.json or .vscode/tasks.json here",
    action_label = #imports > 0 and "write to " .. tasks.FILE or nil,
    action = #imports > 0 and function()
      local prompt = st.exists and (tasks.FILE .. " exists: replace it (a backup is kept)?") or ("Create " .. tasks.FILE .. "?")
      vim.ui.select({ "Import " .. #imports .. " tasks", "Cancel" }, { prompt = prompt }, function(c)
        if c and c:match("^Import") then
          local file = tasks.write_import(st.root, imports)
          tasks.apply_keys()
          notify(("Imported %d tasks into %s"):format(#imports, tasks.FILE))
          edit(file)
        end
      end)
    end or nil,
  })

  table.insert(items, {
    label = "Task file format",
    status = "info",
    value = "example with every field, variables and key styles",
    action_label = "show",
    action = function() M.show_text(tasks.EXAMPLE, "jsonc", " .sdsingh/tasks.json format ") end,
  })

  local es = env.status()
  table.insert(items, {
    label = "Environment file",
    status = es.file and (es.loaded and "ok" or "warn") or "info",
    value = es.file and ("%s · %s"):format(short(es.file), es.loaded and (#es.vars .. " variables loaded") or "not loaded (R to reload)")
      or "none (looks for " .. table.concat(settings.get("env.files"), ", ") .. ")",
    hint = "Why: everything started from Neovim (lazygit commits + git hooks, tasks, terminals) gets these "
      .. "variables, e.g. a Python venv or an SDK. Like direnv; undone when you leave the project.",
    action_label = es.file and "edit" or "create .sdsingh/env.sh",
    action = function()
      local file = es.file
      if not file then
        file = st.root .. "/.sdsingh/env.sh"
        vim.fn.mkdir(st.root .. "/.sdsingh", "p")
        vim.fn.writefile({
          "# Environment for this project, loaded by Neovim when it opens the project.",
          "# Everything started from Neovim (lazygit, git hooks, tasks, terminals) inherits it.",
          "# After editing: save, then Space P → R (or :ProjectEnv reload).",
          "",
          "# source \"$HOME/path/to/venv/bin/activate\"",
          "# source /opt/my-sdk/environment-setup-x86_64-linux",
          "# export MY_VARIABLE=value",
        }, file)
      end
      edit(file)
    end,
  })

  local ignored = vim.fn.system({ "git", "-C", st.root, "check-ignore", "-q", tasks.DIR .. "/x" }) and vim.v.shell_error == 0
  table.insert(items, {
    label = "Keep .sdsingh out of git",
    status = ignored and "ok" or "info",
    value = ignored and "yes (ignored)" or "no: git sees .sdsingh/ (fine if your team should share it)",
    action_label = not ignored and "ignore on this machine only" or nil,
    action = not ignored and function()
      local exclude = vim.fn.systemlist({ "git", "-C", st.root, "rev-parse", "--git-path", "info/exclude" })[1]
      if vim.v.shell_error ~= 0 then return notify("Not a git repository", vim.log.levels.WARN) end
      if exclude:sub(1, 1) ~= "/" then exclude = st.root .. "/" .. exclude end
      vim.fn.mkdir(vim.fn.fnamemodify(exclude, ":h"), "p")
      vim.fn.writefile({ "/" .. tasks.DIR .. "/" }, exclude, "a")
      notify("Added /.sdsingh/ to .git/info/exclude")
      M.render()
    end or nil,
  })
  return st.root, items
end

local function save_claude_token(token)
  local file = vim.fn.expand("~/.zshrc.local")
  local lines = exists(file) and vim.fn.readfile(file) or {}
  lines = vim.tbl_filter(function(l) return not l:match("^%s*export%s+CLAUDE_CODE_OAUTH_TOKEN=") end, lines)
  if token then table.insert(lines, "export CLAUDE_CODE_OAUTH_TOKEN=" .. vim.fn.shellescape(token)) end
  vim.fn.writefile(lines, file)
  vim.uv.fs_chmod(file, 384) -- 0600: only you can read it
  vim.env.CLAUDE_CODE_OAUTH_TOKEN = token
  -- Windows: PowerShell doesn't read ~/.zshrc.local; keep it in your user environment instead
  if require("config.platform").windows then
    if token then
      vim.system({ "setx", "CLAUDE_CODE_OAUTH_TOKEN", token }):wait()
    else
      vim.system({ "reg", "delete", "HKCU\\Environment", "/v", "CLAUDE_CODE_OAUTH_TOKEN", "/f" }):wait()
    end
  end
end

local function claude_action()
  vim.ui.select({
    "1. Get a token: runs `claude setup-token` (log in, then copy the token it prints)",
    "2. Paste the token (saved to ~/.zshrc.local, readable only by you)",
    "3. Remove the token",
  }, { prompt = "Claude Code in the chat sidebar needs CLAUDE_CODE_OAUTH_TOKEN" }, function(c)
    if not c then return end
    if c:match("^1") then
      close()
      in_terminal("claude setup-token", "claude setup-token")
    elseif c:match("^2") then
      local token = vim.trim(vim.fn.inputsecret("Paste CLAUDE_CODE_OAUTH_TOKEN: "))
      if token == "" then return notify("No token entered", vim.log.levels.WARN) end
      save_claude_token(token)
      notify("Token saved to ~/.zshrc.local and active in this Neovim")
      M.render()
    else
      save_claude_token(nil)
      notify("Token removed from ~/.zshrc.local")
      M.render()
    end
  end)
end

local function choose(path, options, prompt, restart_what)
  vim.ui.select(options, {
    prompt = prompt,
    format_item = function(o) return o.text end,
  }, function(o)
    if not o then return end
    settings.set(path, o.value)
    M.render()
    if restart_what then offer_restart(restart_what) end
  end)
end

local function ai_items()
  local host = settings.get("copilot.host")
  local copilot_auth = exists("~/.config/github-copilot/apps.json") or exists("~/.config/github-copilot/hosts.json")
    or exists("~/.config/github-copilot/auth.db")
  local has = function(bin) return vim.fn.executable(bin) == 1 end
  local chat_names = { copilot_acp = "Copilot", claude_code = "Claude Code", codex = "Codex", opencode = "OpenCode" }
  local approval_names = {
    ask = "Ask every time",
    auto = "Auto: reads, edits, safe commands",
    yolo = "YOLO: allow everything",
  }
  return {
    {
      label = "Copilot host",
      status = "info",
      value = host .. (host == "github.com" and "" or "  (GitHub Enterprise)"),
      hint = "github.com, or your company's GitHub Enterprise host (e.g. mycompany.ghe.com).",
      action_label = "change",
      action = function()
        vim.ui.input({ prompt = "Copilot host: ", default = host }, function(v)
          v = v and vim.trim(v):gsub("^https?://", ""):gsub("/$", "")
          if not v or v == "" or v == host then return end
          settings.set("copilot.host", v)
          M.render()
          offer_restart("The Copilot host")
        end)
      end,
    },
    {
      label = "Copilot in the editor",
      status = copilot_auth and "ok" or "missing",
      value = copilot_auth and "signed in" or "not signed in (completions, next-edit suggestions)",
      action_label = "sign in",
      action = function() close() vim.cmd("LspCopilotSignIn") end,
    },
    {
      label = "Copilot CLI / chat",
      status = has("copilot") and "ok" or "missing",
      value = has("copilot") and "installed · type /login once in it" or "not installed (npm i -g @github/copilot)",
      action_label = has("copilot") and "open to log in" or nil,
      action = has("copilot") and function() close() in_terminal("copilot", "copilot  (type /login)") end or nil,
    },
    {
      label = "Claude Code",
      status = (vim.env.CLAUDE_CODE_OAUTH_TOKEN or "") ~= "" and "ok" or (has("claude") and "warn" or "missing"),
      value = (not has("claude") and "not installed · " or "")
        .. ((vim.env.CLAUDE_CODE_OAUTH_TOKEN or "") ~= "" and "token set (chat sidebar works)" or "token missing (chat sidebar needs it)"),
      action_label = "set up token",
      action = claude_action,
    },
    {
      label = "Codex",
      status = exists("~/.codex/auth.json") and "ok" or (has("codex") and "warn" or "missing"),
      value = not has("codex") and "not installed (npm i -g @openai/codex)"
        or exists("~/.codex/auth.json") and ("logged in · method: " .. settings.get("codex.auth"))
        or "not logged in",
      action_label = has("codex") and "log in / method" or nil,
      action = has("codex") and function()
        vim.ui.select({ "Log in (codex login)", "Sign-in method: ChatGPT account", "Sign-in method: API key (OPENAI_API_KEY)" },
          { prompt = "Codex" }, function(c)
            if not c then return end
            if c:match("^Log in") then
              close()
              in_terminal("codex login", "codex login")
            else
              settings.set("codex.auth", c:match("API key") and "api-key" or "chatgpt")
              M.render()
              offer_restart("The Codex sign-in method")
            end
          end)
      end or nil,
    },
    {
      label = "Default chat",
      status = "info",
      value = chat_names[settings.get("chat.default")] or settings.get("chat.default"),
      hint = "Which AI the chat sidebar (Space a o) starts with; Space a 1/2/3/4 pick one directly.",
      action_label = "change",
      action = function()
        choose("chat.default", {
          { text = "Copilot", value = "copilot_acp" },
          { text = "Claude Code", value = "claude_code" },
          { text = "Codex", value = "codex" },
          { text = "OpenCode (local models)", value = "opencode" },
        }, "Chat sidebar starts with", "The default chat")
      end,
    },
    {
      label = "Chat approvals",
      status = "info",
      value = approval_names[settings.get("chat.approval") or "ask"],
      hint = "When the chat agent wants to edit a file or run a command. Ask: every time. Auto: reads, edits and "
        .. "safe commands run, the rest asks. YOLO: everything runs without asking. One chat only: gty in it.",
      action_label = "change",
      action = function()
        vim.ui.select({ "ask", "auto", "yolo" }, {
          prompt = "Chat agents may",
          format_item = function(m) return approval_names[m] end,
        }, function(m)
          if not m then return end
          settings.set("chat.approval", m)
          -- chats already open follow too (unless one was switched with gty)
          local ok, cfg = pcall(require, "codecompanion.config")
          if ok and package.loaded["codecompanion"] then
            pcall(function() cfg.interactions.chat.tools.opts.approval_mode = m end)
          end
          M.render()
        end)
      end,
    },
  }
end

local function editor_items()
  local drivers = settings.get("cpp.query_driver") or {}
  return {
    {
      label = "Theme",
      status = "info",
      value = vim.g.colors_name or "default",
      action_label = "pick (live preview)",
      action = function()
        close()
        local map = vim.fn.maparg(vim.g.mapleader .. "uC", "n", false, true)
        if map.callback then map.callback() else vim.cmd("lua Snacks.picker.colorschemes()") end
      end,
    },
    {
      label = "C/C++ compilers",
      status = "info",
      value = table.concat(drivers, ", "),
      hint = "Compilers clangd may ask for their headers (--query-driver). Add a cross-compiler / SDK, "
        .. "e.g. ~/.sdk*/**/*-g++, or C++ shows \"file not found\" for std headers.",
      action_label = "edit",
      action = function()
        vim.ui.input({ prompt = "Compilers (comma-separated globs): ", default = table.concat(drivers, ", ") }, function(v)
          if not v then return end
          local list = vim.tbl_filter(function(s) return s ~= "" end, vim.tbl_map(vim.trim, vim.split(v, ",")))
          settings.set("cpp.query_driver", list)
          M.render()
          offer_restart("The compiler list for clangd")
        end)
      end,
    },
    {
      label = "Environment file names",
      status = "info",
      value = table.concat(settings.get("env.files"), ", "),
      hint = "Looked for in the project root, first found wins. .envrc also works with direnv in the shell.",
      action_label = "edit",
      action = function()
        vim.ui.input({ prompt = "Env files (comma-separated): ", default = table.concat(settings.get("env.files"), ", ") }, function(v)
          if not v then return end
          settings.set("env.files", vim.tbl_filter(function(s) return s ~= "" end, vim.tbl_map(vim.trim, vim.split(v, ","))))
          require("config.project_env").refresh({ force = true, quiet = true })
          M.render()
        end)
      end,
    },
    {
      label = "Weather (tmux)",
      status = settings.get("weather.name") and "ok" or "info",
      value = settings.get("weather.name") or "off (no location set)",
      hint = "Shown in the tmux status bar (Open-Meteo, no account). Empty input turns it off.",
      action_label = "set city",
      action = function()
        vim.ui.input({ prompt = "City (empty = off): ", default = settings.get("weather.name") or "" }, function(city)
          if not city then return end
          city = vim.trim(city)
          if city == "" then
            settings.set("weather", nil)
            M.render()
            return
          end
          local url = "https://geocoding-api.open-meteo.com/v1/search?count=1&format=json&name=" .. vim.uri_encode(city)
          vim.system({ "curl", "-fsS", "--max-time", "8", url }, { text = true }, vim.schedule_wrap(function(r)
            local ok, data = pcall(vim.json.decode, r.stdout or "")
            local hit = ok and type(data) == "table" and type(data.results) == "table" and data.results[1]
            if not hit then return notify("No place found for \"" .. city .. "\"", vim.log.levels.WARN) end
            settings.set("weather", { name = hit.name, lat = hit.latitude, lon = hit.longitude })
            vim.fn.delete((vim.env.XDG_CACHE_HOME or (vim.env.HOME .. "/.cache")) .. "/tmux-weather")
            notify(("Weather: %s, %s (tmux updates within a minute)"):format(hit.name, hit.country or ""))
            M.render()
          end))
        end)
      end,
    },
    {
      label = "Settings file",
      status = exists(settings.file) and "ok" or "info",
      value = short(settings.file) .. (exists(settings.file) and "" or "  (created on first change)"),
      hint = "Your choices from this panel. Not part of the shared config; copy it to another machine.",
      action_label = "open",
      action = function()
        if not exists(settings.file) then settings.save() end
        edit(settings.file)
      end,
    },
  }
end

---------------------------------------------------------------- render ----

local function build()
  local root, project = project_items()
  return {
    { title = "This project", sub = short(root), items = project },
    { title = "AI", items = ai_items() },
    { title = "Editor", items = editor_items() },
  }
end

local LABEL_W = 26

function M.render()
  if not ui or not vim.api.nvim_buf_is_valid(ui.buf) then return end
  local width = vim.api.nvim_win_get_width(ui.win)
  local lines, marks, rows = { "" }, {}, {}
  local function add(text, hls)
    table.insert(lines, text)
    for _, h in ipairs(hls or {}) do table.insert(marks, { #lines - 1, h[1], h[2], h[3] }) end
  end
  for _, section in ipairs(build()) do
    local head = " ▍ " .. section.title
    add(head .. (section.sub and ("   " .. section.sub) or ""), { { 0, #head, "Title" }, { #head, -1, "Comment" } })
    for _, item in ipairs(section.items) do
      local icon = ICON[item.status] or " "
      local label = item.label .. string.rep(" ", math.max(1, LABEL_W - vim.fn.strdisplaywidth(item.label)))
      local action = item.action_label and ("  ⏎ " .. item.action_label) or ""
      local prefix = "   " .. icon .. " " .. label
      local room = width - vim.fn.strdisplaywidth(prefix) - vim.fn.strdisplaywidth(action) - 1
      local value = item.value
      if vim.fn.strdisplaywidth(value) > room then value = vim.fn.strcharpart(value, 0, math.max(room - 1, 10)) .. "…" end
      local pad = string.rep(" ", math.max(1, room - vim.fn.strdisplaywidth(value) + 1))
      local text = prefix .. value .. pad .. action
      local i0 = #("   ")
      add(text, {
        { i0, i0 + #icon, HL[item.status] or "Comment" },
        { i0 + #icon + 1, #prefix, "Normal" },
        { #text - #action, -1, "Special" },
      })
      rows[#lines] = item
      if item.hint then
        -- wrap long explanations under the item
        local line, indent = "", string.rep(" ", 6)
        for word in item.hint:gmatch("%S+") do
          if line ~= "" and vim.fn.strdisplaywidth(indent .. line .. " " .. word) > width - 2 then
            add(indent .. line, { { 0, -1, "Comment" } })
            rows[#lines] = item
            line = word
          else
            line = line == "" and word or (line .. " " .. word)
          end
        end
        add(indent .. line, { { 0, -1, "Comment" } })
        rows[#lines] = item
      end
    end
    add("")
  end
  local foot = " ⏎ / double-click: change or run · j/k: next item · R: refresh · e: settings file · q: close"
  add(foot, { { 0, -1, "Comment" } })

  vim.bo[ui.buf].modifiable = true
  vim.api.nvim_buf_set_lines(ui.buf, 0, -1, false, lines)
  vim.bo[ui.buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(ui.buf, ns, 0, -1)
  for _, m in ipairs(marks) do
    local line_len = #lines[m[1] + 1]
    vim.api.nvim_buf_set_extmark(ui.buf, ns, m[1], math.min(m[2], line_len),
      { end_col = m[3] == -1 and line_len or math.min(m[3], line_len), hl_group = m[4] })
  end
  ui.rows = rows
  local cfg = vim.api.nvim_win_get_config(ui.win)
  local height = math.min(#lines, vim.o.lines - 4)
  if cfg.height ~= height then
    vim.api.nvim_win_set_config(ui.win, { relative = "editor", height = height, width = cfg.width,
      row = math.floor((vim.o.lines - height) / 2) - 1, col = cfg.col })
  end
end

local function item_rows()
  local list, seen = {}, {}
  for row = 1, vim.api.nvim_buf_line_count(ui.buf) do
    local item = ui.rows[row]
    if item and not seen[item] then
      seen[item] = true
      table.insert(list, row)
    end
  end
  return list
end

local function jump(dir)
  local cur = vim.api.nvim_win_get_cursor(ui.win)[1]
  local list = item_rows()
  local target = list[dir > 0 and 1 or #list]
  for i = (dir > 0 and 1 or #list), (dir > 0 and #list or 1), dir do
    if (dir > 0 and list[i] > cur) or (dir < 0 and list[i] < cur) then
      target = list[i]
      break
    end
  end
  if target then vim.api.nvim_win_set_cursor(ui.win, { target, 0 }) end
end

local function activate()
  local item = ui and ui.rows[vim.api.nvim_win_get_cursor(ui.win)[1]]
  if item and item.action then item.action() end
end

--- read-only float with some text (e.g. the tasks.json format)
function M.show_text(text, ft, title)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(text, "\n"))
  vim.bo[buf].filetype, vim.bo[buf].modifiable, vim.bo[buf].bufhidden = ft, false, "wipe"
  local w = math.min(100, vim.o.columns - 6)
  local h = math.min(vim.api.nvim_buf_line_count(buf), vim.o.lines - 6)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor", width = w, height = h, row = math.floor((vim.o.lines - h) / 2), col = math.floor((vim.o.columns - w) / 2),
    border = "rounded", title = title .. "(q closes · y copies) ", title_pos = "center", style = "minimal", zindex = 70,
  })
  vim.keymap.set("n", "q", function() vim.api.nvim_win_close(win, true) end, { buffer = buf })
  vim.keymap.set("n", "y", function()
    vim.fn.setreg("+", text)
    notify("Copied")
  end, { buffer = buf })
end

function M.open()
  close()
  local width = math.min(120, vim.o.columns - 4)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "sdsingh_setup"
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor", width = width, height = 10, row = 2, col = math.floor((vim.o.columns - width) / 2),
    border = "rounded", title = " Setup ", title_pos = "center", style = "minimal", zindex = 60,
  })
  vim.wo[win].cursorline = true
  vim.wo[win].winhighlight = "NormalFloat:Normal,CursorLine:Visual"
  ui = { buf = buf, win = win, rows = {} }
  M.render()
  jump(1)

  local function map(lhs, fn) vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true }) end
  map("<CR>", activate)
  map("<2-LeftMouse>", activate)
  map("j", function() jump(1) end)
  map("k", function() jump(-1) end)
  map("<Down>", function() jump(1) end)
  map("<Up>", function() jump(-1) end)
  map("R", function()
    require("config.project_env").refresh({ force = true, quiet = true })
    require("config.project_tasks").apply_keys()
    M.render()
    notify("Reloaded the project's tasks and environment")
  end)
  map("e", function() edit(settings.file) end)
  map("q", close)
  map("<Esc>", close)
  -- close when you go to another normal window; choice lists and input boxes (floats) keep it open
  vim.api.nvim_create_autocmd("WinLeave", {
    buffer = buf,
    callback = function()
      vim.schedule(function()
        local cur = vim.api.nvim_get_current_win()
        if ui and cur ~= ui.win and vim.api.nvim_win_get_config(cur).relative == "" then close() end
      end)
    end,
  })
end

function M.setup()
  vim.api.nvim_create_user_command("Setup", M.open, { desc = "Setup panel: tasks, environment, AI logins, settings" })
end

return M
