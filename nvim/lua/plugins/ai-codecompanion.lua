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
      { "<leader>i", "", desc = "+chat sidebar", mode = { "n", "v" } },
      { "<leader>ic", "<cmd>CodeCompanionChat Toggle<cr>", mode = { "n", "v" }, desc = "Toggle chat sidebar" },
      { "<leader>i1", "<cmd>CodeCompanionChat adapter=copilot_acp<cr>", desc = "New chat: Copilot" },
      { "<leader>i2", "<cmd>CodeCompanionChat adapter=claude_code<cr>", desc = "New chat: Claude Code" },
      { "<leader>i3", "<cmd>CodeCompanionChat adapter=codex<cr>", desc = "New chat: Codex" },
      { "<leader>i4", "<cmd>CodeCompanionChat adapter=opencode<cr>", desc = "New chat: OpenCode (local models)" },
      { "<leader>ir", resume_chat, desc = "Resume a previous chat" },
      { "<leader>ia", "<cmd>CodeCompanionActions<cr>", mode = { "n", "v" }, desc = "Actions palette" },
      { "<leader>iA", "<cmd>CodeCompanionChat Add<cr>", mode = "v", desc = "Add selection to chat" },
      { "<C-;>", "<cmd>CodeCompanionChat Toggle<cr>", mode = { "n", "v", "i" }, desc = "Toggle chat sidebar" },
    },
  },
}
