-- Git: branch tree, compare commits/branches, file history, switch branches.
--   Space g t  interactive branch tree (gitgraph): Enter = show commit,
--              select 2 commits (V + j/k) then Enter = compare them
--   Space g c  compare two branches / commits (pick both)
--   Space g v  all current changes vs HEAD (diffview)
--   Space g H  history of the current file
--   Space g w  switch branch (Ctrl+A new branch, Ctrl+X delete)
--   q          close any diffview / tree window
--   (lazygit, Space g g, still does everything else: commit, push, rebase, stash…)

local function refs()
  local out = vim.fn.systemlist({ "git", "for-each-ref", "--format=%(refname:short)", "refs/heads", "refs/remotes", "refs/tags" })
  if vim.v.shell_error ~= 0 then return {} end
  return vim.tbl_filter(function(r) return not r:match("/HEAD$") end, out)
end

local function compare()
  local list = refs()
  if #list == 0 then return vim.notify("Not a git repository", vim.log.levels.WARN) end
  table.insert(list, 1, "HEAD (current)")
  table.insert(list, 2, "Working tree (uncommitted)")
  local function ref(x) return (x:gsub(" %(.*%)$", "")) end
  vim.ui.select(list, { prompt = "Compare FROM (base)" }, function(a)
    if not a then return end
    vim.ui.select(list, { prompt = "Compare " .. ref(a) .. " WITH" }, function(b)
      if not b then return end
      if b:match("^Working tree") then
        vim.cmd("DiffviewOpen " .. ref(a))
      elseif a:match("^Working tree") then
        vim.cmd("DiffviewOpen " .. ref(b))
      else
        vim.cmd("DiffviewOpen " .. ref(a) .. ".." .. ref(b))
      end
    end)
  end)
end

local close = { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close diffview" } }

-- ── From lazygit to a side-by-side diff in the editor, and back ──────────
-- In lazygit press X on a file, commit, commit file or branch: lazygit hides
-- (it keeps running, nothing is lost), the diff opens in the editor, and closing
-- it with q brings lazygit back exactly where you were. Called by the lazygit
-- custom commands in ~/.config/lazygit/config.yml through $NVIM.
local lazygit_term ---@type snacks.win?
function _G.LazygitDiff(kind, a, b, c)
  local cur = vim.api.nvim_get_current_buf()
  lazygit_term = nil
  for _, t in ipairs(Snacks.terminal.list()) do
    if t.buf == cur then lazygit_term = t end
  end
  if lazygit_term then lazygit_term:hide() end
  -- `root` is lazygit's repo folder; paths from lazygit are relative to it
  local root = (kind == "commitfile" and c) or (kind ~= "commitfile" and kind ~= "range" and b) or vim.fn.getcwd()
  local C = "-C" .. vim.fn.fnameescape(root) .. " "
  local function sel(path) return "--selected-file=" .. vim.fn.fnameescape(root .. "/" .. path) .. " " end
  local cmd
  if kind == "file" then
    vim.fn.system({ "git", "-C", root, "ls-files", "--error-unmatch", "--", a })
    if vim.v.shell_error == 0 then -- tracked: show only this file, no untracked noise
      cmd = "DiffviewOpen " .. C .. "--untracked-files=no " .. sel(a) .. "-- " .. vim.fn.fnameescape(a)
    else -- new (untracked) file: diffview can't filter those, so list all and select it
      cmd = "DiffviewOpen " .. C .. sel(a)
    end
  elseif kind == "commit" then
    cmd = "DiffviewOpen " .. C .. a .. "^!"
  elseif kind == "range" then -- two commits selected with v: diff between them, older -> newer
    local from, to = a, b
    root = c or root
    C = "-C" .. vim.fn.fnameescape(root) .. " "
    if from == to then
      cmd = "DiffviewOpen " .. C .. from .. "^!"
    else
      vim.fn.system({ "git", "-C", root, "merge-base", "--is-ancestor", to, from })
      if vim.v.shell_error == 0 then from, to = to, from end
      cmd = "DiffviewOpen " .. C .. from .. ".." .. to
    end
  elseif kind == "commitfile" then
    cmd = "DiffviewOpen " .. C .. sel(b) .. a .. "^! -- " .. vim.fn.fnameescape(b)
  elseif kind == "branch" then
    cmd = "DiffviewOpen " .. C .. "HEAD..." .. a
  end
  vim.schedule(function()
    local ok, err = pcall(vim.cmd, cmd)
    if not ok then
      vim.notify(tostring(err), vim.log.levels.ERROR)
      if lazygit_term then lazygit_term:show() end
    end
  end)
  return ""
end

-- Colours for delta (lazygit's diff viewer), taken from the current theme.
-- Asked for by ~/.local/bin/delta-lazygit each time lazygit draws a diff.
-- Returns "light|dark addBg delBg addEmphBg delEmphBg lineNrFg" ("-" = not set).
function _G.DeltaColors()
  local function hex(group, key)
    local h = vim.api.nvim_get_hl(0, { name = group, link = false })[key]
    return h and string.format("#%06x", h) or "-"
  end
  return table.concat({
    vim.o.background,
    hex("DiffAdd", "bg"), hex("DiffDelete", "bg"),
    hex("DiffText", "bg"), hex("DiffDelete", "bg"),
    hex("LineNr", "fg"),
  }, " ")
end

vim.api.nvim_create_autocmd("User", {
  pattern = "DiffviewViewClosed",
  group = vim.api.nvim_create_augroup("lazygit_diff_return", { clear = true }),
  callback = function()
    local t = lazygit_term
    lazygit_term = nil
    if t and t.buf and vim.api.nvim_buf_is_valid(t.buf) then
      vim.schedule(function()
        t:show()
        vim.cmd.startinsert()
      end)
    end
  end,
})

-- ── Labels above each side of a diff ─────────────────────────────────────
-- "◀ BEFORE  local branch main · remote origin/main · a1b2c3d  Fix login (Jane, 2 days ago)"
-- "AFTER ▶  Working tree (your uncommitted changes)"
local label_cache = {}

local function describe_commit(hash)
  if label_cache[hash] then return label_cache[hash] end
  local refs = vim.fn.systemlist({ "git", "for-each-ref", "--points-at", hash, "--format=%(refname)" })
  local names = {}
  for _, r in ipairs(vim.v.shell_error == 0 and refs or {}) do
    local b = r:match("^refs/heads/(.+)")
    local rm = r:match("^refs/remotes/(.+)")
    local t = r:match("^refs/tags/(.+)")
    if b then table.insert(names, "local branch " .. b)
    elseif rm and not rm:match("/HEAD$") then table.insert(names, "remote " .. rm)
    elseif t then table.insert(names, "tag " .. t) end
  end
  local head = vim.trim(vim.fn.system({ "git", "rev-parse", "HEAD" }))
  if head == hash then table.insert(names, 1, "HEAD") end
  local info = vim.trim(vim.fn.system({ "git", "log", "-1", "--format=%h  %s (%an, %ar)", hash }))
  local text = (#names > 0 and (table.concat(names, " · ") .. " · ") or "") .. info
  label_cache[hash] = text
  return text
end

local function rev_label(rev)
  local RevType = require("diffview.vcs.rev").RevType
  if rev.type == RevType.LOCAL then return "Working tree (your files on disk, incl. uncommitted changes)" end
  if rev.type == RevType.STAGE then return "Staged (index)" end
  if rev.commit then return describe_commit(rev.commit) end
  return "?"
end

local function set_side_label(_, winid, ctx)
  if not ctx.layout_name:match("^diff2") then return end -- merge conflicts keep diffview's OURS/THEIRS labels
  local view = require("diffview.lib").get_current_view()
  local win = view and view.cur_layout and view.cur_layout[ctx.symbol]
  if not (win and win.file and win.file.rev) then return end
  local side = ({ a = "%#DiffSideBefore# ◀ BEFORE %* ", b = "%#DiffSideAfter# AFTER ▶ %* " })[ctx.symbol] or ""
  local text = rev_label(win.file.rev):gsub("%%", "%%%%")
  vim.wo[winid].winbar = side .. text
end

local function label_colors()
  local function fg(name)
    local h = vim.api.nvim_get_hl(0, { name = name, link = false })
    return h.fg
  end
  vim.api.nvim_set_hl(0, "DiffSideBefore", { fg = "#ffffff", bg = fg("DiagnosticError") or 0xcc3333, bold = true })
  vim.api.nvim_set_hl(0, "DiffSideAfter", { fg = "#ffffff", bg = fg("DiagnosticOk") or 0x339933, bold = true })
end
vim.api.nvim_create_autocmd("ColorScheme", { group = vim.api.nvim_create_augroup("diff_side_labels", { clear = true }), callback = label_colors })
label_colors()

return {
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewFileHistory", "DiffviewClose" },
    opts = {
      enhanced_diff_hl = true,
      hooks = {
        diff_buf_win_enter = set_side_label,
        view_opened = function() label_cache = {} end, -- refresh branch names each time
      },
      view = { merge_tool = { layout = "diff3_mixed" } },
      keymaps = { view = { close }, file_panel = { close }, file_history_panel = { close } },
    },
    keys = {
      { "<leader>gv", function()
          if next(require("diffview.lib").views) == nil then vim.cmd("DiffviewOpen") else vim.cmd("DiffviewClose") end
        end, desc = "Changes vs HEAD (toggle diffview)" },
      { "<leader>gH", "<cmd>DiffviewFileHistory %<cr>", desc = "File history (current file)" },
      { "<leader>gH", ":DiffviewFileHistory<cr>", mode = "v", desc = "History of selected lines" },
      { "<leader>gc", compare, desc = "Compare branches / commits" },
    },
  },
  {
    "isakbm/gitgraph.nvim",
    dependencies = { "sindrets/diffview.nvim" },
    opts = {
      symbols = { merge_commit = "M", commit = "*" },
      format = {
        timestamp = "%Y-%m-%d %H:%M",
        fields = { "hash", "timestamp", "author", "branch_name", "tag" },
      },
      hooks = {
        on_select_commit = function(commit) vim.cmd("DiffviewOpen " .. commit.hash .. "^!") end,
        on_select_range_commit = function(from, to) vim.cmd("DiffviewOpen " .. from.hash .. "~1.." .. to.hash) end,
      },
    },
    keys = {
      { "<leader>gt", function()
          vim.cmd("tabnew") -- own tab, so it doesn't replace your files
          require("gitgraph").draw({}, { all = true, max_count = 5000 })
          vim.keymap.set("n", "q", "<cmd>tabclose<cr>", { buffer = true, desc = "Close git tree" })
          require("config.git_tree_menu").attach(vim.api.nvim_get_current_buf()) -- right-click / m: commit menu
        end, desc = "Git branch tree (interactive)" },
    },
  },
  {
    "folke/snacks.nvim",
    keys = {
      -- a branch checked out in another worktree opens that worktree instead (like VS Code)
      { "<leader>gw", function() require("config.worktrees").switch_branch() end, desc = "Switch branch" },
      { "<leader>gW", function() require("config.worktrees").pick() end, desc = "Switch worktree" },
    },
  },
  -- Click the branch name in the status bar -> branch switcher (like VS Code)
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      local b = opts.sections and opts.sections.lualine_b
      for i, c in ipairs(b or {}) do
        if c == "branch" or (type(c) == "table" and c[1] == "branch") then
          local comp = type(c) == "table" and c or { "branch" }
          comp.on_click = function() require("config.worktrees").switch_branch() end
          b[i] = comp
        end
      end
    end,
  },
}
