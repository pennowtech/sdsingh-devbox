-- CodeCompanion: VS Code "Copilot Chat"-style sidebar on the right.
-- One chat window; switch backend with `ga` inside the chat:
--   copilot_acp -> GitHub Copilot via the Copilot CLI (GH_HOST from your settings)
--   claude_code -> Claude Code agent (ACP bridge, uses your `claude` login)
--   codex       -> Codex agent       (ACP bridge, uses your `codex` login)
--   opencode    -> OpenCode agent    (`opencode acp`): your own models from ~/.config/opencode,
--                  e.g. local ones from Ollama or Magnitude (OpenAI-compatible servers)
--
-- NOTE: CodeCompanion's HTTP "copilot" adapter is hard-wired to github.com,
-- so it cannot talk to GitHub Enterprise hosts. All backends here are ACP agents.
-- Inline ghost-text/next-edit comes from copilot-native + sidekick instead.
-- Resume an earlier chat: pick the agent, then pick one of its saved sessions.
-- (The agents keep their own history; CodeCompanion's /resume lists it.)
local function resume_chat()
  local agents = {
    { "Copilot", "copilot_acp" },
    { "Claude Code", "claude_code" },
    { "Codex", "codex" },
    { "OpenCode (local models)", "opencode" },
  }
  vim.ui.select(agents, { prompt = "Resume a chat with", format_item = function(a) return a[1] end }, function(a)
    if not a then return end
    vim.cmd("CodeCompanionChat adapter=" .. a[2])
    local chat = require("codecompanion").last_chat()
    local tries = 0
    local timer = vim.uv.new_timer()
    timer:start(200, 200, vim.schedule_wrap(function()
      tries = tries + 1
      local conn = chat and chat.acp_connection
      if conn and conn:is_ready() and conn:can_list_sessions() then
        timer:stop(); timer:close()
        require("codecompanion.interactions.chat.slash_commands.builtin.resume")
          .new({ Chat = chat, config = {}, context = {} })
          :execute()
      elseif tries > 100 then -- 20 s
        timer:stop(); timer:close()
        vim.notify("Agent didn't start; type /resume in the chat instead", vim.log.levels.WARN)
      end
    end))
  end)
end

-- A hidden chat keeps its agent (Copilot CLI, Claude, Codex: 200-450 MB each) running.
-- After 15 minutes hidden and idle the agent is stopped; the chat stays as it is, and your next
-- message starts the agent again and reloads the same session, so the conversation goes on.
-- Agents that cannot reload a session are left running (stopping them would lose the conversation).
local function idle_ms() return (vim.g.chat_agent_idle_minutes or 15) * 60 * 1000 end -- read when the chat hides
local idle = {} ---@type table<integer, uv.uv_timer_t>

local function cancel_idle(buf)
  local t = idle[buf]
  idle[buf] = nil
  if t and not t:is_closing() then t:stop() t:close() end
end

local function stop_idle_agent(buf)
  local ok, chat = pcall(function() return require("codecompanion").buf_get_chat(buf) end)
  if not ok or not chat or chat.current_request or chat.ui:is_visible() then return end
  local conn = chat.acp_connection
  if not (conn and conn:is_ready() and conn.session_id and conn:can_load_session()) then return end
  local session = conn.session_id
  -- Not conn:disconnect(): that also closes the session, and some agents then delete it.
  pcall(function() conn._state.handle:kill("sigterm") end)
  chat.acp_connection = require("codecompanion.acp").new({ adapter = chat.adapter, chat = chat, session_id = session })
end

local group = vim.api.nvim_create_augroup("codecompanion_idle_agent", { clear = true })
vim.api.nvim_create_autocmd("User", {
  group = group,
  pattern = "CodeCompanionChatHidden",
  callback = function(ev)
    local buf = ev.data and ev.data.bufnr
    if not buf then return end
    cancel_idle(buf)
    local t = vim.uv.new_timer()
    if not t then return end
    idle[buf] = t
    t:start(idle_ms(), 0, vim.schedule_wrap(function()
      cancel_idle(buf)
      stop_idle_agent(buf)
    end))
  end,
})
vim.api.nvim_create_autocmd("User", {
  group = group,
  pattern = { "CodeCompanionChatOpened", "CodeCompanionChatClosed", "CodeCompanionChatSubmitted" },
  callback = function(ev)
    if ev.data and ev.data.bufnr then cancel_idle(ev.data.bufnr) end
  end,
})

return {
  {
    "olimorris/codecompanion.nvim",
    dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
    cmd = { "CodeCompanion", "CodeCompanionChat", "CodeCompanionActions", "CodeCompanionCmd" },
    opts = {
      adapters = {
        acp = {
          -- copilot_acp: inherits GH_HOST (Copilot host setting) from lua/plugins/ai-copilot.lua
          claude_code = function()
            return require("codecompanion.adapters").extend("claude_code", {
              -- uses claude-agent-acp (default). Needs CLAUDE_CODE_OAUTH_TOKEN:
              -- run `claude setup-token` once and export the token in ~/.zshrc.local (Space P -> Claude Code)
            })
          end,
          codex = function()
            return require("codecompanion.adapters").extend("codex", {
              -- "chatgpt" = `codex login`; "api-key" = OPENAI_API_KEY (Space P → Codex sign-in method)
              defaults = { auth_method = require("config.settings").get("codex.auth") or "chatgpt" },
            })
          end,
          opencode = function()
            -- opencode.json can use {env:WINDOWS_HOST} for servers on Windows (Ollama, Magnitude)
            vim.env.WINDOWS_HOST = vim.env.WINDOWS_HOST or require("config.platform").windows_host()
            return require("codecompanion.adapters").extend("opencode", {
              defaults = { timeout = 60000 }, -- first start loads its providers
            })
          end,
        },
      },
      interactions = {
        chat = {
          adapter = require("config.settings").get("chat.default") or "copilot_acp", -- Space P → Default chat
          -- how the agent's permission requests (edit a file, run a command) are answered in new chats:
          -- "ask" every time, "auto" (reads, edits and safe commands; asks for the rest) or
          -- "yolo" (everything, no questions). Space P → Chat approvals; per chat: gty
          tools = { opts = { approval_mode = require("config.settings").get("chat.approval") or "ask" } },
        },
      },
      display = {
        chat = {
          window = { layout = "vertical", position = "right", width = 0.38 },
        },
      },
    },
    keys = {
      -- Under Space a with the CLI panel and Copilot keys (sections: lua/plugins/ai-menu.lua)
      { "<leader>ao", "<cmd>CodeCompanionChat Toggle<cr>", mode = { "n", "v" }, desc = "Show / hide chat sidebar" },
      { "<leader>a1", "<cmd>CodeCompanionChat adapter=copilot_acp<cr>", desc = "New chat: Copilot" },
      { "<leader>a2", "<cmd>CodeCompanionChat adapter=claude_code<cr>", desc = "New chat: Claude Code" },
      { "<leader>a3", "<cmd>CodeCompanionChat adapter=codex<cr>", desc = "New chat: Codex" },
      { "<leader>a4", "<cmd>CodeCompanionChat adapter=opencode<cr>", desc = "New chat: OpenCode (local models)" },
      { "<leader>ah", resume_chat, desc = "Resume a previous chat (history)" },
      { "<leader>am", "<cmd>CodeCompanionActions<cr>", mode = { "n", "v" }, desc = "Chat actions menu (explain, fix, tests…)" },
      { "<leader>aA", "<cmd>CodeCompanionChat Add<cr>", mode = "v", desc = "Add selection to chat" },
      { "<C-;>", "<cmd>CodeCompanionChat Toggle<cr>", mode = { "n", "v", "i" }, desc = "Toggle chat sidebar" },
    },
  },
}
