-- File explorer like VS Code: show dot files/folders (.vscode, .zed, .sdsingh, .github …) and
-- git-ignored files (.envrc, build/ …, shown dimmed). Folders open only when clicked, so big
-- ignored folders cost nothing. Inside the explorer: H hides / shows dot files, I ignored files.
-- A tab bar on top ("Explorer | Source Control 3") switches the sidebar to the git changes
-- (lua/config/scm.lua). Space g e / Ctrl+Shift+G = Source Control, Ctrl+Shift+E = Explorer.
local function scm() return require("config.scm") end

-- the tab bar is drawn by these globals; they load config/scm.lua on first use, so they also
-- work when the explorer opens at startup (`nvim .`)
_G.SidebarTabs = { bar = function() return scm().bar() end }
function _G.SidebarTabClick(...) return scm().click(...) end

-- top level, not a plugin `init` (lazy.nvim keeps only one `init` per plugin)
vim.api.nvim_create_autocmd("User", { pattern = "VeryLazy", once = true, callback = function() scm().setup() end })

return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        sources = {
          explorer = {
            hidden = true,
            ignored = true,
            exclude = { ".git" },
            win = { list = { wo = { winbar = "%!v:lua.SidebarTabs.bar()" } } },
            -- the sidebar with the search box at the bottom, so the tab bar is the top line in
            -- both Explorer and Source Control (switching doesn't make it jump)
            layout = {
              preview = false,
              layout = {
                backdrop = false,
                width = 40,
                min_width = 40,
                height = 0,
                position = "left",
                border = "none",
                box = "vertical",
                { win = "list", border = "none" },
                { win = "input", height = 1, border = true, title = "{title} {live} {flags}", title_pos = "center" },
              },
            },
          },
        },
      },
    },
    keys = {
      { "<leader>ge", function() scm().toggle() end, desc = "Source Control sidebar (git changes)" },
      { "<C-S-g>", function() scm().show() end, mode = { "n", "i", "t" }, desc = "Source Control sidebar" },
      { "<C-S-e>", function() scm().show_explorer() end, mode = { "n", "i", "t" }, desc = "Explorer sidebar" },
    },
  },
  {
    "akinsho/bufferline.nvim",
    opts = function(_, opts)
      opts.options = opts.options or {}
      opts.options.offsets = opts.options.offsets or {}
      table.insert(opts.options.offsets, { filetype = "sdsingh_scm", text = "", highlight = "Directory" })
      -- a file shown as a diff from Source Control: its tab reads "Diff <name>"
      local name_formatter = opts.options.name_formatter
      opts.options.name_formatter = function(buf)
        local d = buf.bufnr and vim.api.nvim_buf_is_valid(buf.bufnr) and vim.b[buf.bufnr].sdsingh_diff
        if d then return "Diff " .. d end
        if name_formatter then return name_formatter(buf) end
      end
    end,
  },
}
