-- Colour schemes
--   Space u C  picker with live preview; the current theme is marked ● and selected.
--   Whatever you pick is remembered across restarts (saved in stdpath("data")/colorscheme).
--
-- Dark:  material-*, monokai-pro*, vscode, onedark, kanagawa-wave, rose-pine, github_dark*,
--        carbonfox / nightfox, tokyonight-night/storm/moon, catppuccin-mocha/macchiato/frappe
-- Light: github_light*, rose-pine-dawn, kanagawa-lotus, dayfox / dawnfox, material-lighter,
--        catppuccin-latte, tokyonight-day, monokai-pro-light

local FALLBACK = "tokyonight"
local state_file = vim.fn.stdpath("data") .. "/colorscheme"

local function saved()
  local ok, lines = pcall(vim.fn.readfile, state_file)
  return ok and lines[1] and lines[1] ~= "" and lines[1] or FALLBACK
end

local function picker()
  -- the name you picked (e.g. monokai-pro-light), not the theme's internal name (monokai-pro)
  local current = vim.g.colorscheme_picked or vim.g.colors_name
  Snacks.picker.pick({
    source = "colorschemes",
    title = "Colorschemes  (current: " .. (current or "?") .. ")",
    finder = function(_, ctx)
      local items, seen = {}, {}
      for _, it in ipairs(require("snacks.picker.source.vim").colorschemes()) do
        if not seen[it.text] then
          seen[it.text] = true
          items[#items + 1] = it
        end
      end
      table.sort(items, function(a, b) return a.text < b.text end)
      for i, it in ipairs(items) do
        if it.text == current then
          it.current = true
          ctx.picker.list:set_target(i) -- start the cursor on the current theme
        end
      end
      return items
    end,
    format = function(item)
      if item.current then
        return { { "● ", "DiagnosticOk" }, { item.text, "Special" }, { "  (current)", "Comment" } }
      end
      return { { "  " }, { item.text } }
    end,
  })
end

-- monokai-pro: the explorer paints folder names / tree lines with a sidebar
-- background that doesn't match the window, and folder names are too faint
-- (worst in monokai-pro-light). Re-colour them with the theme's own palette.
local function fix_monokai_explorer(name)
  local light = name == "monokai-pro-light"
  local c = light
      and { folder = "#1c8ca8", dir = "#706b6e", tree = "#bfb9ba", text = "#29242a", hidden = "#a59fa0" }
    or { folder = "#78dce8", dir = "#939293", tree = "#5b595c", text = "#fcfcfa", hidden = "#727072" }
  local set = vim.api.nvim_set_hl
  set(0, "Directory", { fg = c.folder, bold = true })
  set(0, "SnacksPickerDirectory", { fg = c.folder, bold = true })
  set(0, "SnacksPickerDir", { fg = c.dir })
  set(0, "SnacksPickerTree", { fg = c.tree })
  set(0, "SnacksPickerPathHidden", { fg = c.hidden })
  set(0, "SnacksPickerPathIgnored", { fg = c.hidden, italic = true })
  set(0, "NormalFloat", { fg = c.text, bg = vim.api.nvim_get_hl(0, { name = "NormalFloat" }).bg })
end

local theme = function(repo, extra)
  return vim.tbl_extend("force", { repo, lazy = true, priority = 1000 }, extra or {})
end

return {
  -- start with the last theme you picked
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function()
        if not pcall(vim.cmd.colorscheme, saved()) then
          vim.cmd.colorscheme(FALLBACK)
        end
      end,
    },
    init = function()
      vim.api.nvim_create_autocmd("ColorScheme", {
        pattern = "monokai-pro*",
        group = vim.api.nvim_create_augroup("monokai_explorer_fix", { clear = true }),
        callback = function(ev) fix_monokai_explorer(ev.match) end,
      })
      -- Remember the name passed to :colorscheme. Themes often report a different
      -- internal name (kanagawa-wave -> "kanagawa"), so track ColorSchemePre.
      local group = vim.api.nvim_create_augroup("remember_colorscheme", { clear = true })
      local pending, timer = nil, nil
      vim.api.nvim_create_autocmd("ColorSchemePre", {
        group = group,
        callback = function(ev) pending = ev.match end,
      })
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = group,
        callback = function(ev)
          if ev.match ~= pending then return end -- inner/nested load
          vim.g.colorscheme_picked = pending
          -- debounce: the picker's live previews are followed by the final choice
          if timer and not timer:is_closing() then timer:stop() timer:close() end -- a stopped defer_fn timer is not closed for you
          timer = vim.defer_fn(function()
            pcall(vim.fn.writefile, { vim.g.colorscheme_picked }, state_file)
          end, 300)
        end,
      })
    end,
  },

  {
    "folke/snacks.nvim",
    keys = {
      { "<leader>uC", picker, desc = "Colorschemes (live preview, current marked)" },
    },
  },

  -- themes (only loaded when selected)
  theme("marko-cerovac/material.nvim", { opts = {} }),
  theme("loctvl842/monokai-pro.nvim", { opts = {} }),
  theme("Mofiqul/vscode.nvim", { opts = {} }),
  theme("navarasu/onedark.nvim", { opts = {} }),
  theme("rebelot/kanagawa.nvim", { opts = {} }),
  theme("rose-pine/neovim", { name = "rose-pine", opts = {} }),
  theme("projekt0n/github-nvim-theme", { name = "github-theme", opts = {} }),
  theme("EdenEast/nightfox.nvim", { opts = {} }),
}
