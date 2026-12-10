-- Markdown: render-markdown.nvim (in-buffer rendering) + markdown-preview.nvim (browser).
-- Enabled via the `lang.markdown` extra; this file only tweaks it.
--   <leader>um  toggle in-editor rendering
--   <leader>cp  live preview in the Windows browser
return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    opts = {
      render_modes = { "n", "c", "t" }, -- raw text while you're in insert mode
      anti_conceal = { enabled = true }, -- show raw markdown on the cursor line
      heading = { sign = false, icons = { "󰲡 ", "󰲣 ", "󰲥 ", "󰲧 ", "󰲩 ", "󰲫 " } },
      checkbox = { enabled = true },
      pipe_table = { preset = "round" },
      code = { sign = false, width = "block", right_pad = 1 },
    },
  },
  {
    "iamcco/markdown-preview.nvim",
    init = function()
      -- WSL: open the preview URL in the Windows default browser
      vim.cmd([[
        function! MkdpOpenInWindows(url)
          call jobstart(['/mnt/c/WINDOWS/explorer.exe', a:url], {'detach': v:true})
        endfunction
      ]])
      vim.g.mkdp_browserfunc = "MkdpOpenInWindows"
      vim.g.mkdp_echo_preview_url = 1
      vim.g.mkdp_auto_close = 1
      vim.g.mkdp_theme = "dark"
    end,
  },
  {
    "mfussenegger/nvim-lint",
    opts = {
      linters = {
        ["markdownlint-cli2"] = {
          args = { "--config", vim.fn.expand("~/.config/markdownlint/.markdownlint-cli2.yaml"), "-" },
        },
      },
    },
  },
}
