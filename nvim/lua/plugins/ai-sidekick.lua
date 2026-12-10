-- sidekick.nvim: Copilot Next-Edit-Suggestions + a right-hand panel that runs
-- any AI CLI (codex, copilot, claude, ...).  Keys: <leader>a…  and <C-.>
return {
  {
    "folke/sidekick.nvim",
    opts = {
      nes = { enabled = true },
      cli = {
        watch = true, -- reload buffers when the agent edits files
        win = {
          layout = "right",
          split = { width = 90 }, -- columns
        },
        mux = { enabled = false }, -- set true (tmux) to keep sessions alive after quitting nvim
        tools = {
          codex = { cmd = { "codex" } },
          copilot = { cmd = { "copilot", "--banner" } }, -- uses GH_HOST (Copilot host setting)
          claude = { cmd = { "claude" } },
          -- same agents, opening their own "pick a previous session" list
          ["claude (resume)"] = { cmd = { "claude", "--resume" } },
          ["copilot (resume)"] = { cmd = { "copilot", "--banner", "--resume" } },
          ["codex (resume)"] = { cmd = { "codex", "resume" } },
        },
      },
    },
    keys = {
      -- quick launchers for each agent
      { "<leader>ax", function() require("sidekick.cli").toggle({ name = "codex", focus = true }) end, desc = "Codex" },
      { "<leader>ag", function() require("sidekick.cli").toggle({ name = "copilot", focus = true }) end, desc = "Copilot CLI" },
      { "<leader>ar", function()
          vim.ui.select({ "claude", "copilot", "codex" }, { prompt = "Resume a CLI session" }, function(n)
            if n then require("sidekick.cli").toggle({ name = n .. " (resume)", focus = true }) end
          end)
        end, desc = "Resume a previous CLI session" },
      { "<leader>ak", function() require("sidekick.cli").toggle({ name = "claude", focus = true }) end, desc = "Claude CLI (plain)" },
    },
  },
}
