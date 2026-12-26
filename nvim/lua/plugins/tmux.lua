-- tmux: move between Neovim windows and tmux panes with the same keys.
--   Ctrl+J / Ctrl+K / Ctrl+L  down / up / right (window or tmux pane)
--   Ctrl+W h                  left  (Ctrl+H stays "Replace in file")
--   Ctrl+\                    previous pane
-- Outside tmux these keys just move between Neovim windows, as before.

-- tmux theme follows Neovim's theme, when switched on in tmux's theme picker
-- (Prefix T -> "Follow Neovim's theme"). Debounced so live previews don't flood tmux.
if vim.env.TMUX then
  local timer
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("tmux_theme_follow", { clear = true }),
    callback = function(ev)
      if vim.fn.filereadable(vim.fn.expand("~/.config/tmux/theme-follow-nvim")) == 0 then return end
      if timer and not timer:is_closing() then timer:stop() timer:close() end -- a stopped defer_fn timer is not closed for you
      timer = vim.defer_fn(function()
        local name = vim.g.colorscheme_picked or ev.match
        vim.system({ vim.fn.expand("~/.local/bin/tmux-theme"), "nvim", name, vim.o.background })
      end, 500)
    end,
  })
end

return {
  {
    "christoomey/vim-tmux-navigator",
    cmd = { "TmuxNavigateLeft", "TmuxNavigateDown", "TmuxNavigateUp", "TmuxNavigateRight", "TmuxNavigatePrevious" },
    init = function()
      vim.g.tmux_navigator_no_mappings = 1
      vim.g.tmux_navigator_disable_when_zoomed = 1 -- don't jump out of a zoomed pane
    end,
    keys = {
      { "<C-w>h", "<cmd>TmuxNavigateLeft<cr>", desc = "Window/pane left" },
      { "<C-j>", "<cmd>TmuxNavigateDown<cr>", desc = "Window/pane below" },
      { "<C-k>", "<cmd>TmuxNavigateUp<cr>", desc = "Window/pane above" },
      { "<C-l>", "<cmd>TmuxNavigateRight<cr>", desc = "Window/pane right" },
      { "<C-\\>", "<cmd>TmuxNavigatePrevious<cr>", desc = "Previous window/pane" },
    },
  },
}
