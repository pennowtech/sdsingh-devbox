-- GitHub Copilot via the native LSP (copilot-language-server).
-- Host from your settings (Space P → Copilot host): github.com, or a GitHub Enterprise
-- host such as "mycompany.ghe.com". Sign in once with  :LspCopilotSignIn
local host = require("config.settings").get("copilot.host") or "github.com"
local enterprise = host ~= "github.com"

-- Also used by the Copilot CLI (`copilot`) and chat when launched from Neovim.
if enterprise then vim.env.GH_HOST = vim.env.GH_HOST or host end

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        copilot = {
          settings = enterprise and {
            ["github-enterprise"] = { uri = "https://" .. host },
            -- http = { proxy = "http://proxy:port", proxyStrictSSL = true },
          } or {},
        },
      },
    },
  },
}
