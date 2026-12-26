-- Space a q: AI usage popup, like VS Code's Copilot status menu. Asks the Copilot language
-- server (already signed in) for the quota: premium requests, chat, completions, reset date.
-- Claude's usage lives in Claude itself: `\usage` in a Claude chat, `/usage` in Space C c.
local M = {}

local function bar(pct, width)
  local filled = math.floor(pct / 100 * width + 0.5)
  return string.rep("█", filled) .. string.rep("░", width - filled)
end

local function fmt_date(s)
  local y, m, d = (s or ""):match("^(%d+)-(%d+)-(%d+)")
  if not y then return s or "?" end
  local t = os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 })
  local days = math.max(0, math.floor((t - os.time()) / 86400 + 0.5))
  return ("%s (in %d day%s)"):format(os.date("%d %b %Y", t), days, days == 1 and "" or "s")
end

local function copilot_client()
  return vim.lsp.get_clients({ name = "copilot" })[1]
end

---@param q table checkQuota result
local function render(q)
  local lines, hls = {}, {}
  local function add(text, hl)
    table.insert(lines, text)
    if hl then table.insert(hls, { #lines - 1, hl }) end
  end
  add("  GitHub Copilot  ·  plan: " .. (q.copilotPlan or "?"), "Title")
  add("")
  -- token-based billing: no chat model is included, every chat answer counts as premium
  local token_based = q.tokenBasedBillingEnabled == true
  local rows = {
    { "Premium requests", q.premiumInteractions, token_based and "every chat model, auto included" or "Claude, GPT-6 … in chat" },
    { "Chat", not token_based and q.chat or nil, "standard models" },
    { "Completions", q.completions, "inline suggestions" },
  }
  local warn
  for _, r in ipairs(rows) do
    local s = r[2]
    if s then
      if s.unlimited then
        add(("  %-17s ∞ unlimited"):format(r[1]), "DiagnosticOk")
      else
        local left = s.percentRemaining or 0
        local hl = left <= 0 and "DiagnosticError" or left < 20 and "DiagnosticWarn" or "DiagnosticOk"
        add(("  %-17s %s  %d / %d used, %d%% left"):format(r[1], bar(100 - left, 20),
          s.creditsUsed or 0, s.entitlement or 0, left), hl)
        if left <= 0 then
          warn = { r[1] .. " used up.", s.overagePermitted and "Extra requests are billed."
            or (token_based and "Copilot chat stops until the reset: every model is premium."
              or "Premium models may be refused or replaced by a standard one until the reset."),
            token_based and not s.overagePermitted and "Meanwhile use Claude Code (Space a 2) or Codex (Space a 3)." or nil }
        end
      end
      add("  " .. string.rep(" ", 17) .. " " .. r[3], "Comment")
    end
  end
  add("")
  add("  Resets: " .. fmt_date(q.resetDate))
  if warn then
    add("")
    add("  ⚠ " .. warn[1], "DiagnosticWarn")
    for i = 2, #warn do add("    " .. warn[i], "DiagnosticWarn") end
  end
  add("")
  add("  Claude Code: type \\usage in a Claude chat (Space a 2), or /usage in Space C c", "Comment")
  add("  r refresh · q close", "Comment")
  return lines, hls
end

local win ---@type snacks.win?

local function show(lines, hls)
  if win and win:valid() then win:close() end
  local width = 0
  for _, l in ipairs(lines) do width = math.max(width, vim.fn.strdisplaywidth(l)) end
  win = Snacks.win({
    text = lines,
    title = " AI usage ",
    title_pos = "center",
    border = "rounded",
    width = width + 2,
    height = #lines,
    position = "float",
    backdrop = false,
    bo = { filetype = "ai_usage", modifiable = false },
    wo = { wrap = false, cursorline = false },
    keys = { q = "close", ["<Esc>"] = "close", r = function() M.open() end },
  })
  local ns = vim.api.nvim_create_namespace("ai_usage")
  for _, h in ipairs(hls) do
    vim.api.nvim_buf_set_extmark(win.buf, ns, h[1], 0, { end_row = h[1], end_col = #lines[h[1] + 1], hl_group = h[2] })
  end
end

function M.open()
  local client = copilot_client()
  if not client then
    return show({ "  Copilot isn't running in this Neovim.", "  Switch it on with Space a c (it is off until you do), then Space a q.", "",
      "  Claude Code: type \\usage in a Claude chat (Space a 2), or /usage in Space C c", "  q close" },
      { { 0, "DiagnosticWarn" }, { 3, "Comment" }, { 4, "Comment" } })
  end
  client:request("checkQuota", vim.empty_dict(), function(err, result)
    vim.schedule(function()
      if err or not result then
        return show({ "  Couldn't get the Copilot usage:", "  " .. (err and (err.message or vim.inspect(err)) or "no answer"), "", "  r retry · q close" },
          { { 0, "DiagnosticError" } })
      end
      show(render(result))
    end)
  end)
end

return M
