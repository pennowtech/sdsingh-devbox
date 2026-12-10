-- Git worktrees, like VS Code: a branch that is checked out in another worktree can't be
-- checked out again, so switching to it offers to open that worktree instead:
--   * Switch this Neovim to the worktree (like VS Code's "Open in Current Window")
--   * Open it in a new tmux window      (like VS Code's "Open in New Window")
-- Space g w (switch branch) uses this automatically; Space g W lists all worktrees.
local M = {}

local function git(args, cwd)
  local out = vim.fn.systemlist(vim.list_extend({ "git", "-C", cwd or vim.fn.getcwd() }, args))
  return vim.v.shell_error == 0 and out or nil
end

local function toplevel(cwd)
  local out = git({ "rev-parse", "--show-toplevel" }, cwd)
  return out and out[1] or nil
end

---@return {path:string, branch:string?, head:string?, detached:boolean}[]
function M.list(cwd)
  local list, cur = {}, nil
  for _, line in ipairs(git({ "worktree", "list", "--porcelain" }, cwd) or {}) do
    local path = line:match("^worktree (.+)$")
    if path then
      cur = { path = path, detached = false }
      table.insert(list, cur)
    elseif cur then
      cur.branch = line:match("^branch refs/heads/(.+)$") or cur.branch
      cur.head = line:match("^HEAD (%x+)") or cur.head
      if line == "detached" then cur.detached = true end
    end
  end
  return list
end

local function short(path)
  return vim.fn.fnamemodify(path, ":t")
end

-- Switch this Neovim to another worktree: cd there, close the old worktree's (saved) files,
-- reopen the file you were on at the same place in the new worktree.
function M.open_here(path)
  local old = toplevel()
  local function go()
    local cur_file = vim.api.nvim_buf_get_name(0)
    local rel = old and cur_file:sub(1, #old + 1) == old .. "/" and cur_file:sub(#old + 2) or nil
    local had_explorer = #Snacks.picker.get({ source = "explorer" }) > 0
    if had_explorer then
      for _, p in ipairs(Snacks.picker.get({ source = "explorer" })) do p:close() end
    end
    vim.cmd.cd(vim.fn.fnameescape(path))
    -- open the same file in the new worktree (or an empty buffer), then drop the old worktree's buffers
    local target = rel and path .. "/" .. rel
    if target and vim.uv.fs_stat(target) then
      vim.cmd.edit(vim.fn.fnameescape(target))
    else
      vim.cmd.enew()
    end
    local kept = 0
    if old then
      for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        local name = vim.api.nvim_buf_get_name(buf)
        if vim.bo[buf].buflisted and name:sub(1, #old + 1) == old .. "/" then
          if vim.bo[buf].modified then
            kept = kept + 1
          else
            pcall(vim.api.nvim_buf_delete, buf, {})
          end
        end
      end
    end
    if had_explorer then Snacks.explorer({ cwd = path }) end
    local wt = M.find(path)
    vim.notify(("Workspace: %s%s%s"):format(short(path),
      wt and wt.branch and ("  (" .. wt.branch .. ")") or "",
      kept > 0 and ("\nKept " .. kept .. " unsaved file(s) from " .. short(old)) or ""),
      vim.log.levels.INFO, { title = "Worktree" })
  end
  local modified = vim.tbl_filter(function(b) return vim.bo[b].buflisted and vim.bo[b].modified end, vim.api.nvim_list_bufs())
  if #modified == 0 then return go() end
  vim.ui.select({ "Save all and switch", "Switch (keep unsaved files open)", "Cancel" }, {
    prompt = #modified .. " unsaved file(s)",
  }, function(choice)
    if choice == "Save all and switch" then
      vim.cmd("silent! wall")
      go()
    elseif choice and choice:match("^Switch") then
      go()
    end
  end)
end

function M.open_tmux(path)
  if not vim.env.TMUX then
    return vim.notify("Not inside tmux. In a terminal run:\n  cd " .. path .. " && nvim", vim.log.levels.WARN, { title = "Worktree" })
  end
  vim.fn.system({ "tmux", "new-window", "-c", path, "-n", short(path), "nvim" })
  if vim.v.shell_error ~= 0 then vim.notify("tmux new-window failed", vim.log.levels.ERROR, { title = "Worktree" }) end
end

function M.find(path)
  for _, wt in ipairs(M.list(path)) do
    if wt.path == path then return wt end
  end
end

-- ask how to open a worktree
function M.choose(wt, reason)
  local label = short(wt.path) .. (wt.branch and ("  (" .. wt.branch .. ")") or "")
  vim.ui.select({
    { text = "Switch this Neovim to " .. label, fn = M.open_here },
    { text = "Open in a new tmux window", fn = M.open_tmux },
    { text = "Copy its folder path", fn = function(p)
      vim.fn.setreg("+", p)
      vim.notify("Copied " .. p, vim.log.levels.INFO, { title = "Worktree" })
    end },
  }, {
    prompt = reason or ("Worktree " .. label),
    format_item = function(c) return c.text end,
  }, function(choice)
    if choice then choice.fn(wt.path) end
  end)
end

-- Space g w: branch picker; a branch that lives in another worktree opens that worktree
function M.switch_branch()
  Snacks.picker.git_branches({
    all = true,
    confirm = function(picker, item)
      local branch = item and item.branch
      local name = branch and (branch:match("^remotes/[^/]+/(.+)$") or branch)
      local here = toplevel()
      for _, wt in ipairs(name and M.list() or {}) do
        if wt.branch == name and wt.path ~= here then
          picker:close()
          return M.choose(wt, name .. " is checked out in worktree " .. short(wt.path))
        end
      end
      Snacks.picker.actions.git_checkout(picker, item)
    end,
  })
end

-- Space g W: all worktrees of this repository
function M.pick()
  local here = toplevel()
  local items = {}
  for i, wt in ipairs(M.list()) do
    local current = wt.path == here
    table.insert(items, {
      idx = i, wt = wt, current = current, file = wt.path, dir = true,
      text = short(wt.path) .. " " .. (wt.branch or "") .. " " .. wt.path,
    })
  end
  if #items == 0 then return vim.notify("Not in a git repository", vim.log.levels.WARN) end
  Snacks.picker.pick({
    title = "Worktrees  (Enter = open)",
    items = items,
    sort = { fields = { "idx" } },
    layout = { preset = "select" },
    format = function(item)
      local wt = item.wt
      return {
        { item.current and "● " or "  ", "Special" },
        { short(wt.path) .. string.rep(" ", math.max(1, 26 - #short(wt.path))), item.current and "Title" or "Normal" },
        { (wt.branch or (wt.detached and "(detached " .. (wt.head or ""):sub(1, 7) .. ")") or "") .. "  ", "Special" },
        { vim.fn.fnamemodify(wt.path, ":~"), "Comment" },
      }
    end,
    confirm = function(picker, item)
      picker:close()
      if not item then return end
      if item.current then return vim.notify("Already in " .. short(item.wt.path), vim.log.levels.INFO, { title = "Worktree" }) end
      M.choose(item.wt)
    end,
  })
end

return M
