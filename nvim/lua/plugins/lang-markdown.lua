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
    -- The plugin's prebuilt server binary crashes (segfault), so Space c p silently did nothing.
    -- Run its server with node instead: install the server's modules (msgpack-lite is missing
    -- from its package.json; --no-save keeps the plugin's files untouched for updates) and
    -- remove the binary, which the plugin would otherwise prefer.
    build = function(plugin)
      local out = vim.fn.system({ "bash", "-c", "cd " .. vim.fn.shellescape(plugin.dir .. "/app") .. " && npm install --omit=dev --no-package-lock --no-audit --no-fund"
        .. " && npm install --no-save --no-package-lock --no-audit --no-fund msgpack-lite"
        .. " && rm -f bin/markdown-preview-*" })
      if vim.v.shell_error ~= 0 then error("markdown-preview: npm install failed:\n" .. out) end
    end,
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
  -- ```mermaid blocks: syntax colours in the editor (the diagram itself is drawn by Space c p;
  -- a terminal can't show images)
  { "nvim-treesitter/nvim-treesitter", opts = { ensure_installed = { "mermaid" } } },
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
