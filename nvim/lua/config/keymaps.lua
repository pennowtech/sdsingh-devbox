-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- ── VS Code-style shortcuts ─────────────────────────────────────────────
local map = vim.keymap.set
map("n", "<C-p>", function() Snacks.picker.files() end, { desc = "Quick Open (files)" })
map("n", "<C-e>", function() Snacks.explorer() end, { desc = "Toggle Explorer sidebar" })
map({ "n", "i", "v" }, "<C-a>", "<esc>ggVG", { desc = "Select All" })
map("n", "<F2>", ":IncRename ", { desc = "Rename Symbol" })
-- F12 / Shift+F12 (if your laptop sends End instead, press Fn+F12 or enable Fn-Lock; gd / gr always work)
map("n", "<F12>", function() Snacks.picker.lsp_definitions() end, { desc = "Go to Definition" })
map("n", "<S-F12>", function() Snacks.picker.lsp_references() end, { desc = "Find References" })
map("n", "<F24>", function() Snacks.picker.lsp_references() end, { desc = "Find References" }) -- some terminals send Shift+F12 as F24
map("n", "<A-Left>", "<C-o>", { desc = "Navigate Back" })
map("n", "<A-Right>", "<C-i>", { desc = "Navigate Forward" })

-- Find / replace like VS Code.
-- Ctrl+Shift+<key> reaches Neovim because Windows Terminal sends it as a CSI-u
-- sequence (see "actions" in the Windows Terminal settings.json).
map("n", "<C-f>", function() Snacks.picker.lines() end, { desc = "Find in file" })
map("n", "<C-h>", function()
  require("grug-far").open({ prefills = { paths = vim.fn.expand("%") } })
end, { desc = "Replace in file (window-left is still <C-w>h)" })
-- Search in files with VS Code toggles: Alt+C case, Alt+W word, Alt+R regex,
-- Alt+F files to include, Alt+E files to exclude (lua/config/search.lua)
map("n", "<C-S-f>", function() require("config.search").open() end, { desc = "Find in files" })
map("x", "<C-S-f>", function() require("config.search").open_selection() end, { desc = "Find selection in files" })
map({ "n", "x" }, "<C-S-h>", function()
  local grug = require("grug-far")
  if vim.fn.mode():match("[vV]") then grug.with_visual_selection() else grug.open() end
end, { desc = "Replace in files" })
map("n", "<C-S-p>", function() Snacks.picker.commands() end, { desc = "Command Palette" })
map({ "n", "x" }, "<M-F>", function() LazyVim.format({ force = true }) end, { desc = "Format document (Shift+Alt+F)" })

-- Ctrl+Click = Go to Definition (VS Code). Alt+Left goes back.
map("n", "<C-LeftMouse>", function()
  local pos = vim.fn.getmousepos()
  if pos.winid == 0 or pos.line == 0 then return end
  -- in build output (task panel, terminals): open the clicked file:line instead
  if require("config.task_jump").is_output(vim.api.nvim_win_get_buf(pos.winid)) then
    return require("config.task_jump").click_then_open()
  end
  vim.api.nvim_set_current_win(pos.winid)
  vim.api.nvim_win_set_cursor(pos.winid, { pos.line, math.max(pos.column - 1, 0) })
  vim.lsp.buf.definition()
end, { desc = "Go to Definition (Ctrl+Click)" })

-- terminals: double-click / Ctrl+click / gf on a file:line (e.g. a compiler error) opens it
vim.api.nvim_create_autocmd("TermOpen", {
  callback = function(ev) require("config.task_jump").attach(ev.buf, { enter = false }) end,
})

-- Space h: all shortcuts from KEYMAPS.md, grouped by category, searchable
vim.keymap.set("n", "<leader>h", function() require("config.help").open() end, { desc = "Help: all shortcuts" })

-- new tab keeps the file explorer / task panel that were open
vim.keymap.set("n", "<leader><tab><tab>", function() require("config.tab_panels").new_tab() end, { desc = "New Tab" })

-- Space / and Space s g / s G: the same search window as Ctrl+Shift+F, with the VS Code
-- toggles (Alt+C case, Alt+W whole word, Alt+R regex, Alt+F include, Alt+E exclude)
local function search_root() require("config.search").open({ cwd = LazyVim.root() }) end
map("n", "<leader>/", search_root, { desc = "Grep (Root Dir)" })
map("n", "<leader>sg", search_root, { desc = "Grep (Root Dir)" })
map("n", "<leader>sG", function() require("config.search").open() end, { desc = "Grep (cwd)" })

-- Toggle line wrap (VS Code: Alt+Z). In a diff, both sides wrap together so they stay aligned.
local function wrap_windows()
  if not vim.wo.diff then return { vim.api.nvim_get_current_win() } end
  return vim.tbl_filter(function(w) return vim.wo[w].diff end, vim.api.nvim_tabpage_list_wins(0))
end
local wrap_toggle = Snacks.toggle({
  name = "Wrap",
  get = function() return vim.wo.wrap end,
  set = function(on)
    for _, w in ipairs(wrap_windows()) do
      vim.wo[w].wrap, vim.wo[w].linebreak = on, on
    end
  end,
})
wrap_toggle:map("<leader>uw")
map({ "n", "i", "x" }, "<A-z>", function() wrap_toggle:toggle() end, { desc = "Toggle Wrap" })

-- Setup panel: project tasks / environment, AI logins, per-user settings (lua/config/setup_panel.lua)
require("config.setup_panel").setup()
map("n", "<leader>P", function() require("config.setup_panel").open() end, { desc = "Setup (preferences)" })

-- Space i q: AI usage (Copilot premium requests / chat / completions, reset date), like VS Code
vim.keymap.set("n", "<leader>iq", function() require("config.ai_usage").open() end, { desc = "AI usage (Copilot quota)" })
