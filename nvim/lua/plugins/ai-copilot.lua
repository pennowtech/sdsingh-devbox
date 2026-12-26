-- GitHub Copilot via the native LSP (copilot-language-server).
-- Host from your settings (Space P → Copilot host): github.com, or a GitHub Enterprise
-- host such as "mycompany.ghe.com". Sign in once with  :LspCopilotSignIn
--
-- On demand: Copilot does not start by itself (it takes ~300 MB in every Neovim).
-- Space a c switches it on (inline suggestions and next edits) and off again, which stops it.
-- Set "copilot": { "autostart": true } in your settings to have it on from the start.
local settings = require("config.settings")
local host = settings.get("copilot.host") or "github.com"
local enterprise = host ~= "github.com"

-- Also used by the Copilot CLI (`copilot`) and chat when launched from Neovim.
if enterprise then vim.env.GH_HOST = vim.env.GH_HOST or host end

vim.g.copilot_on = settings.get("copilot.autostart") == true

-- A server that was still starting when Copilot was switched off: stop it once it attaches.
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("copilot_on_demand", { clear = true }),
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client and client.name == "copilot" and not vim.g.copilot_on then client:stop() end
  end,
})

local function set_copilot(on)
  vim.g.copilot_on = on
  if on then
    vim.lsp.enable("copilot") -- starts it for the open buffers
  else
    vim.lsp.enable("copilot", false) -- stops the running server
    vim.lsp.enable("copilot") -- stays registered; the root_dir gate below keeps it from starting
  end
end

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        copilot = {
          -- Only start while switched on. (Not calling on_dir means: don't start for this buffer.)
          root_dir = function(bufnr, on_dir)
            if vim.g.copilot_on then on_dir(vim.fs.root(bufnr, ".git")) end
          end,
          settings = enterprise and {
            ["github-enterprise"] = { uri = "https://" .. host },
            -- http = { proxy = "http://proxy:port", proxyStrictSSL = true },
          } or {},
        },
      },
    },
  },
  {
    "folke/snacks.nvim",
    keys = {
      {
        "<leader>ac",
        function()
          set_copilot(not vim.g.copilot_on)
          vim.notify("Copilot " .. (vim.g.copilot_on and "on" or "off (stopped)"), vim.log.levels.INFO, { title = "Copilot" })
        end,
        desc = "Copilot on/off (inline suggestions, next edits)",
      },
    },
  },
}
