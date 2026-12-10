-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

-- Language servers only on real files. Diff view's old-version side ("diffview://…"),
-- git blobs ("fugitive://", "gitsigns://") etc. aren't files on disk; clangd rejects them
-- with "clangd only supports 'file' URI scheme" on every cursor move.
local function is_virtual(buf)
  local scheme = vim.api.nvim_buf_get_name(buf):match("^(%a[%w+.-]*)://")
  return scheme ~= nil and scheme ~= "file"
end
-- don't even start a server for them: some (marksman) crash on the first non-file URI
local lsp_start = vim.lsp.start
---@diagnostic disable-next-line: duplicate-set-field
vim.lsp.start = function(config, opts)
  local buf = opts and opts.bufnr or 0
  if buf == 0 then buf = vim.api.nvim_get_current_buf() end
  if vim.api.nvim_buf_is_valid(buf) and is_virtual(buf) then return nil end
  return lsp_start(config, opts)
end
-- and detach anything that attaches another way
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("lsp_real_files_only", { clear = true }),
  callback = function(ev)
    local name = vim.api.nvim_buf_get_name(ev.buf)
    local scheme = name:match("^(%a[%w+.-]*)://")
    if scheme and scheme ~= "file" then
      vim.schedule(function()
        if vim.api.nvim_buf_is_valid(ev.buf) and vim.lsp.get_client_by_id(ev.data.client_id) then
          vim.lsp.buf_detach_client(ev.buf, ev.data.client_id)
        end
      end)
    end
  end,
})

-- right-click menu in the diff view's file list (stage / unstage / discard / copy path …)
require("config.diffview_menu").setup()

-- per-project environment from <project>/.envrc (e.g. a Python venv the git hooks need)
require("config.project_env").setup()
