-- UI fixes
-- Tab bar (bufferline): file-type icons must use the background of *their* tab
-- (selected / visible / background) in every theme.
--  * themable=false: icon colours are normal (not "default") highlights, so they
--    can be overwritten when the theme changes.
--  * Some themes (monokai-pro) apply themselves in several passes; bufferline
--    recomputes on the first pass and caches icon colours from half-applied
--    values. Re-sync once the theme has settled.
local function resync()
  local ok, cfg = pcall(require, "bufferline.config")
  if not ok or not cfg.get() then return end
  local hl = require("bufferline.highlights")
  for name in pairs(vim.api.nvim_get_hl(0, {})) do
    if name:match("^BufferLine") and name:match("Icon") then vim.api.nvim_set_hl(0, name, {}) end
  end
  hl.reset_icon_hl_cache()
  hl.set_all(cfg.update_highlights())
  vim.cmd.redrawtabline()
end

-- ── Panel tint ───────────────────────────────────────────────────────────
-- Task panel, terminals, AI chat and problem lists get a background that is a
-- little lighter (dark themes) or darker (light themes) than the editor, so they
-- stand apart like VS Code's panels. Recomputed for every theme.
local PANEL = {
  amount = 0.06, -- how strong the tint is (0.03 subtle … 0.12 strong)
  filetypes = {
    OverseerList = true, OverseerOutput = true, -- task panel
    snacks_terminal = true, -- Ctrl+/ and Space f t
    codecompanion = true, -- AI chat sidebar
    trouble = true, qf = true, -- problem / quickfix lists
  },
  terminals = true, -- every terminal buffer (task output, Claude Code, sidekick)
}

local function blend(rgb, target, a)
  local function ch(c, t) return math.floor(c + (t - c) * a + 0.5) end
  local r, g, b = bit.rshift(rgb, 16), bit.band(bit.rshift(rgb, 8), 0xff), bit.band(rgb, 0xff)
  local tr, tg, tb = bit.rshift(target, 16), bit.band(bit.rshift(target, 8), 0xff), bit.band(target, 0xff)
  return ch(r, tr) * 0x10000 + ch(g, tg) * 0x100 + ch(b, tb)
end

local function set_panel_hl()
  local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
  if not normal.bg then return end -- transparent theme: nothing to tint
  local r, g, b = bit.rshift(normal.bg, 16), bit.band(bit.rshift(normal.bg, 8), 0xff), bit.band(normal.bg, 0xff)
  local dark = (0.299 * r + 0.587 * g + 0.114 * b) < 128
  local bg = blend(normal.bg, dark and 0xffffff or 0x000000, PANEL.amount)
  vim.api.nvim_set_hl(0, "PanelNormal", { fg = normal.fg, bg = bg })
  vim.api.nvim_set_hl(0, "PanelEndOfBuffer", { fg = bg, bg = bg })

  -- Popup menus (right-click menu, completion list): rounded border and a
  -- background a bit further from the editor's than the panels.
  local menu_bg = blend(normal.bg, dark and 0xffffff or 0x000000, PANEL.amount * 1.8)
  local border = blend(normal.bg, dark and 0xffffff or 0x000000, 0.35)
  local pmenu = vim.api.nvim_get_hl(0, { name = "Pmenu", link = false })
  vim.api.nvim_set_hl(0, "Pmenu", { fg = pmenu.fg or normal.fg, bg = menu_bg })
  vim.api.nvim_set_hl(0, "PmenuBorder", { fg = border, bg = menu_bg })
  vim.api.nvim_set_hl(0, "PmenuShadow", { bg = blend(normal.bg, 0x000000, 0.3) })
end

local WINHL = "Normal:PanelNormal,NormalNC:PanelNormal,EndOfBuffer:PanelEndOfBuffer,SignColumn:PanelNormal,StatusLine:StatusLine"

local function is_panel(buf)
  return PANEL.filetypes[vim.bo[buf].filetype] or (PANEL.terminals and vim.bo[buf].buftype == "terminal")
end

local function tint_windows()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    local buf = vim.api.nvim_win_get_buf(win)
    local cfg = vim.api.nvim_win_get_config(win)
    if cfg.relative == "" then -- splits only; floating windows already have their own look
      local cur = vim.wo[win].winhighlight
      if is_panel(buf) then
        if cur ~= WINHL then vim.wo[win].winhighlight = WINHL end
      elseif cur == WINHL then
        vim.wo[win].winhighlight = "" -- window now shows a normal file again
      end
    end
  end
end

vim.o.pumborder = "rounded" -- border around popup / right-click menus

-- Startup hooks at top level (lazy.nvim keeps only one `init` per plugin).
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("bufferline_icon_resync", { clear = true }),
  callback = function() vim.defer_fn(resync, 50) end,
})
do
  local group = vim.api.nvim_create_augroup("panel_tint", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = function() vim.defer_fn(set_panel_hl, 60) end,
  })
  vim.api.nvim_create_autocmd({ "BufWinEnter", "FileType", "TermOpen", "WinNew", "WinEnter" }, {
    group = group,
    callback = function() vim.schedule(tint_windows) end,
  })
  vim.api.nvim_create_autocmd("User", { pattern = "VeryLazy", once = true, callback = set_panel_hl })
end

return {
  {
    "akinsho/bufferline.nvim",
    opts = { options = { themable = false } },
  },
}
