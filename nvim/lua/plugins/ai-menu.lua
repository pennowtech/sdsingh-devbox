-- Space a: every AI key in one popup, in sections with a heading line each:
--   Chat sidebar (CodeCompanion), CLI agents panel (sidekick), Copilot.
-- which-key has no separators, so a heading is an entry with a hidden key, and a sorter
-- keeps each section's keys under its heading.
local sections = {
  { title = "Chat sidebar", keys = { "1", "2", "3", "4", "o", "h", "m", "A" } },
  { title = "CLI agents panel", keys = { "a", "s", "x", "g", "k", "r", "t", "f", "v", "p", "d" } },
  { title = "Copilot", keys = { "c", "q" } },
}

-- Heading keys: function keys nobody has, shown without a key label.
local heading_key = {} ---@type table<string, true>
local rank = {} ---@type table<string, number>  key after Space a -> position in the popup
local spec = { { "<leader>a", group = "ai", mode = { "n", "v" } } }
for s, section in ipairs(sections) do
  local key = "<F" .. (30 + s) .. ">"
  heading_key[key] = true
  rank[key] = s * 100
  for i, k in ipairs(section.keys) do rank[k] = s * 100 + i end
  local line = "── " .. section.title .. " " .. string.rep("─", math.max(3, 28 - vim.fn.strdisplaywidth(section.title)))
  -- a real (do-nothing) mapping, so which-key lists it
  vim.keymap.set({ "n", "v" }, "<leader>a" .. key, "<Nop>", { desc = line })
  table.insert(spec, { "<leader>a" .. key, desc = line, icon = { icon = "", hl = "WhichKeyGroup" }, mode = { "n", "v" } })
end

local function under_ai(item)
  local parent = item.parent
  return parent and parent.keys and (parent.keys == "<leader>a" or vim.keycode(parent.keys) == vim.keycode("<leader>a"))
end

return {
  {
    "folke/which-key.nvim",
    opts = function(_, opts)
      opts.spec = vim.list_extend(opts.spec or {}, spec)
      local sort = opts.sort or { "local", "order", "group", "alphanum", "mod" }
      -- first: the section order inside Space a (everything else ties at 0 and sorts as before)
      opts.sort = vim.list_extend({ function(item)
        if not under_ai(item) then return 0 end
        return rank[item.raw_key] or 900
      end }, sort)
      opts.replace = opts.replace or {}
      opts.replace.key = opts.replace.key or { function(key) return require("which-key.view").format(key) end }
      table.insert(opts.replace.key, 1, function(key)
        if heading_key[key] then return "" end
      end)
    end,
  },
}
