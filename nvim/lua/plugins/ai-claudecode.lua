-- Claude Code ⇄ Neovim (like the VS Code "Claude Code" extension)
-- Proposed edits open as native diffs; Claude sees your selection & open files.
-- Keys live under <leader>C so they don't clash with sidekick (<leader>a).
return {
  {
    "coder/claudecode.nvim",
    dependencies = { "folke/snacks.nvim" },
    cmd = { "ClaudeCode", "ClaudeCodeFocus", "ClaudeCodeSend", "ClaudeCodeAdd", "ClaudeCodeTreeAdd" },
    opts = {
      terminal_cmd = vim.fn.expand("~/.local/bin/claude"),
      terminal = {
        split_side = "right",
        split_width_percentage = 0.38,
      },
      diff_opts = {
        layout = "vertical",
        open_in_new_tab = false,
      },
    },
    keys = {
      { "<leader>C", "", desc = "+claude code", mode = { "n", "v" } },
      { "<leader>Cc", "<cmd>ClaudeCode<cr>", desc = "Toggle Claude" },
      { "<leader>Cf", "<cmd>ClaudeCodeFocus<cr>", desc = "Focus Claude" },
      { "<leader>Cr", "<cmd>ClaudeCode --resume<cr>", desc = "Resume session" },
      { "<leader>CC", "<cmd>ClaudeCode --continue<cr>", desc = "Continue last session" },
      { "<leader>Cm", "<cmd>ClaudeCodeSelectModel<cr>", desc = "Select model" },
      { "<leader>Cb", "<cmd>ClaudeCodeAdd %<cr>", desc = "Add current buffer" },
      { "<leader>Cs", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "Send selection" },
      { "<leader>Cs", "<cmd>ClaudeCodeTreeAdd<cr>", desc = "Add file from tree", ft = { "snacks_picker_list", "neo-tree", "oil" } },
      { "<leader>Ca", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Accept diff" },
      { "<leader>Cd", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Deny diff" },
      { "<C-,>", "<cmd>ClaudeCodeFocus<cr>", desc = "Focus Claude", mode = { "n", "t", "i", "x" } },
    },
  },
}
