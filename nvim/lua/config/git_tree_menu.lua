-- Right-click menu for the branch tree (Space g t), like VS Code's Git Graph.
-- Right-click a commit (or press m on it) for: copy branch / hash / message,
-- compare (select, with selected, with working tree), open changes, reset the
-- current branch here, interactive rebase, edit the commit message.
local M = {}
local selected ---@type {hash:string, label:string}?
local tree_win ---@type integer?

local function git(args)
  local out = vim.fn.systemlist(vim.list_extend({ "git" }, args))
  return vim.v.shell_error == 0, out
end

local function copy(text, what)
  vim.fn.setreg("+", text)
  vim.fn.setreg('"', text)
  if vim.fn.executable("clip.exe") == 1 then vim.system({ "clip.exe" }, { stdin = text }) end
  vim.notify(what .. ":\n" .. text, vim.log.levels.INFO, { title = "Copied" })
end

-- commit on the cursor's row of the tree
local function current()
  local ok, draw = pcall(require, "gitgraph.draw")
  if not ok or not draw.graph then return end
  local row = vim.api.nvim_win_get_cursor(0)[1]
  local c = require("gitgraph.utils").get_commit_from_row(draw.graph, row)
  if not c then vim.notify("No commit on this line", vim.log.levels.WARN) end
  return c
end

local function short(c) return c.hash:sub(1, 7) .. "  " .. (c.msg or "") end

local function redraw()
  if tree_win and vim.api.nvim_win_is_valid(tree_win) then
    vim.api.nvim_win_call(tree_win, function()
      local line = vim.api.nvim_win_get_cursor(0)[1]
      require("gitgraph").draw({}, { all = true, max_count = 5000 })
      pcall(vim.api.nvim_win_set_cursor, 0, { line, 0 })
      M.attach(vim.api.nvim_get_current_buf())
    end)
  end
end

-- run an interactive git command in a floating terminal; redraw the tree after
local function run_in_terminal(cmd, env)
  local term = Snacks.terminal.open(cmd, {
    cwd = vim.fn.getcwd(),
    env = vim.tbl_extend("force", { GIT_EDITOR = "nvim" }, env or {}),
    auto_close = true, -- closes by itself when git succeeds; stays open on errors
    win = { position = "float", width = 0.85, height = 0.85, title = " " .. table.concat(cmd, " ") .. " " },
  })
  vim.api.nvim_create_autocmd("TermClose", {
    buffer = term.buf,
    once = true,
    callback = function()
      local status = vim.v.event.status
      vim.schedule(function()
        redraw()
        if status == 0 then
          vim.notify("Done: " .. table.concat(cmd, " "), vim.log.levels.INFO, { title = "git" })
        else
          vim.notify("git failed (see the terminal). Fix it there, or run git rebase --abort.\nClose the terminal with q.", vim.log.levels.ERROR, { title = "git" })
        end
      end)
    end,
  })
end

local function is_ancestor_of_head(hash) return (git({ "merge-base", "--is-ancestor", hash, "HEAD" })) end

-- warn before rewriting commits that are already on a remote branch
local function confirm_rewrite(hash, what, go)
  local _, remotes = git({ "branch", "-r", "--contains", hash })
  if #remotes == 0 then return go() end
  vim.ui.select({ "Yes, continue", "Cancel" }, {
    prompt = what .. ": this commit is already pushed (" .. vim.trim(remotes[1]) .. "). You will need to force-push. Continue?",
  }, function(choice) if choice == "Yes, continue" then go() end end)
end

M.actions = {
  copy_branch = function(c)
    local names = {}
    for _, n in ipairs(c.branch_names or {}) do
      n = vim.trim((n:gsub("^HEAD %-> ", "")))
      if n ~= "" and n ~= "HEAD" and not n:match("/HEAD$") then table.insert(names, n) end
    end
    if #names == 0 then return vim.notify("No branch points at this commit", vim.log.levels.WARN) end
    if #names == 1 then return copy(names[1], "Branch name") end
    vim.ui.select(names, { prompt = "Copy which branch name?" }, function(n) if n then copy(n, "Branch name") end end)
  end,
  copy_hash = function(c)
    local _, full = git({ "rev-parse", c.hash })
    copy(full[1] or c.hash, "Commit hash")
  end,
  copy_message = function(c)
    local _, msg = git({ "log", "-1", "--format=%B", c.hash })
    copy(vim.trim(table.concat(msg, "\n")), "Commit message")
  end,
  select_compare = function(c)
    selected = { hash = c.hash, label = short(c) }
    vim.notify("Selected for compare:\n" .. selected.label .. "\nNow right-click another commit → Compare with selected", vim.log.levels.INFO, { title = "Git tree" })
  end,
  compare_selected = function(c)
    if not selected then return vim.notify("First right-click a commit → Select for compare", vim.log.levels.WARN) end
    local a, b = selected.hash, c.hash
    if a == b then return vim.notify("That's the same commit", vim.log.levels.WARN) end
    if (git({ "merge-base", "--is-ancestor", b, a })) then a, b = b, a end -- older on the left
    vim.cmd("DiffviewOpen " .. a .. ".." .. b)
  end,
  compare_working = function(c) vim.cmd("DiffviewOpen " .. c.hash) end,
  open_changes = function(c) vim.cmd("DiffviewOpen " .. c.hash .. "^!") end,
  reset_soft = function(c) M.reset(c, "soft") end,
  reset_mixed = function(c) M.reset(c, "mixed") end,
  reset_hard = function(c) M.reset(c, "hard") end,
  rebase = function(c)
    if not is_ancestor_of_head(c.hash) then
      return vim.notify("This commit is not part of the current branch", vim.log.levels.WARN)
    end
    local base = (git({ "rev-parse", "--verify", "-q", c.hash .. "^" })) and c.hash .. "^" or "--root"
    confirm_rewrite(c.hash, "Interactive rebase", function()
      run_in_terminal({ "git", "rebase", "-i", "--autostash", base })
    end)
  end,
  edit_message = function(c)
    local _, head = git({ "rev-parse", "HEAD" })
    if head[1] == c.hash then
      return confirm_rewrite(c.hash, "Edit message", function()
        run_in_terminal({ "git", "commit", "--amend", "--only" })
      end)
    end
    if not is_ancestor_of_head(c.hash) then
      return vim.notify("This commit is not part of the current branch", vim.log.levels.WARN)
    end
    local _, merges = git({ "rev-list", "--merges", c.hash .. "..HEAD" })
    if #merges > 0 then
      return vim.notify("Merge commits come after this one; reword it in lazygit (Space g g → r) instead", vim.log.levels.WARN)
    end
    local base = (git({ "rev-parse", "--verify", "-q", c.hash .. "^" })) and c.hash .. "^" or "--root"
    confirm_rewrite(c.hash, "Edit message", function()
      -- the todo list's first line is this commit: turn its "pick" into "reword"
      run_in_terminal({ "git", "rebase", "-i", "--autostash", base }, { GIT_SEQUENCE_EDITOR = "sed -i '1s/^pick /reword /'" })
    end)
  end,
}

function M.reset(c, mode)
  local _, branch = git({ "branch", "--show-current" })
  local name = branch[1] ~= "" and branch[1] or "HEAD"
  local desc = ({
    soft = "keep the undone commits' changes STAGED",
    mixed = "keep the undone commits' changes as UNSTAGED edits",
    hard = "DISCARD the undone commits AND all uncommitted changes",
  })[mode]
  vim.ui.select({ "Reset " .. mode, "Cancel" }, {
    prompt = ("Move %s to %s (%s)?"):format(name, short(c), desc),
  }, function(choice)
    if choice ~= "Reset " .. mode then return end
    local ok, out = git({ "reset", "--" .. mode, c.hash })
    vim.notify(table.concat(out, "\n"), ok and vim.log.levels.INFO or vim.log.levels.ERROR, { title = "git reset --" .. mode })
    vim.cmd("checktime")
    redraw()
  end)
end

function M.run(name)
  local c = current()
  if c then M.actions[name](c) end
end

local function define_menu()
  pcall(vim.cmd, "aunmenu GitTree")
  local entries = {
    { "Copy\\ Branch\\ Name", "copy_branch" },
    { "Copy\\ Commit\\ Hash", "copy_hash" },
    { "Copy\\ Commit\\ Message", "copy_message" },
    { "-1-" },
    { "Open\\ Changes", "open_changes" },
    { "Select\\ for\\ Compare", "select_compare" },
    { "Compare\\ with\\ Selected", "compare_selected" },
    { "Compare\\ with\\ Working\\ Changes", "compare_working" },
    { "-2-" },
    { "Reset\\ Current\\ Branch\\ Here.Soft\\ (keep\\ changes\\ staged)", "reset_soft" },
    { "Reset\\ Current\\ Branch\\ Here.Mixed\\ (keep\\ changes\\ unstaged)", "reset_mixed" },
    { "Reset\\ Current\\ Branch\\ Here.Hard\\ (discard\\ changes)", "reset_hard" },
    { "Interactive\\ Rebase\\ from\\ Here", "rebase" },
    { "Edit\\ Commit\\ Message", "edit_message" },
  }
  for _, e in ipairs(entries) do
    if e[2] then
      vim.cmd(("anoremenu GitTree.%s <Cmd>lua require('config.git_tree_menu').run('%s')<CR>"):format(e[1], e[2]))
    else
      vim.cmd(("anoremenu GitTree.%s <Nop>"):format(e[1]))
    end
  end
end

-- called after the tree is drawn in the current window
function M.attach(buf)
  tree_win = vim.api.nvim_get_current_win()
  define_menu()
  local o = { buffer = buf, silent = true }
  -- right-click: move to the clicked line, then show this menu (not the file menu)
  vim.keymap.set("n", "<RightMouse>", "<LeftMouse><Cmd>popup GitTree<CR>", vim.tbl_extend("force", o, { desc = "Commit menu" }))
  vim.keymap.set("n", "m", "<Cmd>popup GitTree<CR>", vim.tbl_extend("force", o, { desc = "Commit menu" }))
  vim.keymap.set("n", "R", redraw, vim.tbl_extend("force", o, { desc = "Refresh the tree" }))
end

return M
