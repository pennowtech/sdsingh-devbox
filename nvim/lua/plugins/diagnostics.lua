-- Diagnostics: choose how noisy errors/warnings/hints are.
--   <leader>uv  cycle level: all → warnings+errors → errors only → hidden
--   <leader>ud  toggle diagnostics completely (LazyVim default)
-- Change DEFAULT_LEVEL to pick what you see at startup.
local DEFAULT_LEVEL = 1 -- 1=all, 2=warn+, 3=errors, 4=off

local S = vim.diagnostic.severity
local levels = {
  { name = "all (hint+)", min = S.HINT },
  { name = "warnings + errors", min = S.WARN },
  { name = "errors only", min = S.ERROR },
  { name = "hidden (signs only for errors)", min = nil },
}

local function apply(i)
  vim.g.diag_level = i
  local l = levels[i]
  local cfg = vim.diagnostic.config() or {}
  local vt = type(cfg.virtual_text) == "table" and cfg.virtual_text or {}
  if l.min then
    vim.diagnostic.config({
      virtual_text = vim.tbl_extend("force", vt, { severity = { min = l.min } }),
      underline = { severity = { min = l.min } },
      signs = vim.tbl_extend("force", type(cfg.signs) == "table" and cfg.signs or {}, { severity = { min = l.min } }),
    })
  else
    vim.diagnostic.config({
      virtual_text = false,
      underline = false,
      signs = vim.tbl_extend("force", type(cfg.signs) == "table" and cfg.signs or {}, { severity = { min = S.ERROR } }),
    })
  end
end

return {
  {
    "neovim/nvim-lspconfig",
    init = function()
      vim.api.nvim_create_autocmd("LspAttach", {
        once = true,
        callback = function() apply(vim.g.diag_level or DEFAULT_LEVEL) end,
      })
    end,
    keys = {
      {
        "<leader>uv",
        function()
          local i = (vim.g.diag_level or DEFAULT_LEVEL) % #levels + 1
          apply(i)
          vim.notify("Diagnostics: " .. levels[i].name, vim.log.levels.INFO, { title = "Diagnostics" })
        end,
        desc = "Cycle diagnostic level",
      },
    },
  },
}
