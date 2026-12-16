-- Task runner (VS Code "Run Task"): overseer.nvim
--   * .vscode/tasks.json  -> loaded natively by overseer
--     (VS Code-only vars like ${command:cmake.buildDirectory} are NOT resolved)
--   * .zed/tasks.json     -> loaded by lua/config/zed.lua as "zed: <label>"
--   * .zed/keymap*.json   -> its task::Spawn bindings become Neovim keymaps
--   * .sdsingh/tasks.json -> tasks with their own shortcut keys (lua/config/project_tasks.lua)
-- NOTE: startup hooks live at the top level (not in a plugin's `init`): when
-- several files configure the same plugin, lazy.nvim keeps only one `init`.
vim.api.nvim_create_autocmd("User", {
  pattern = "VeryLazy",
  once = true,
  callback = function()
    require("config.zed").setup()
    require("config.project_tasks").setup() -- .sdsingh/tasks.json: tasks + shortcut keys
    require("config.task_hover").setup() -- mouse-hover tooltip with the full task name
  end,
})

-- Task list rows: an icon instead of the status word (✓ done, ✗ failed, → running …)
local STATUS_ICON = {
  SUCCESS = { "\u{f00c}", "DiagnosticOk" }, -- check
  FAILURE = { "\u{f00d}", "DiagnosticError" }, -- cross
  RUNNING = { "\u{f061}", "DiagnosticInfo" }, -- right arrow
  PENDING = { "\u{f017}", "Comment" }, -- clock: not started yet
  CANCELED = { "\u{f05e}", "DiagnosticWarn" }, -- stopped
}

local function render_task(task)
  local r = require("overseer.render")
  local icon = STATUS_ICON[task.status] or { task.status, "Overseer" .. task.status }
  local ret = { { { icon[1], icon[2] }, { " " }, { task.name, "OverseerTask" } } }
  vim.list_extend(ret, r.source_lines(task))
  table.insert(ret, r.join(r.duration(task), r.time_since_completed(task, { hl_group = "Comment" })))
  vim.list_extend(ret, r.result_lines(task, { oneline = true }))
  vim.list_extend(ret, r.output_lines(task, { num_lines = 1 }))
  return r.remove_empty_lines(ret)
end

-- The task list shares the bottom panel with the task output. A sidebar opened or closed later
-- (file explorer, Source Control) takes columns from the list or gives it all the freed ones.
-- Keep the list at its width: 40 columns, or whatever you last dragged it to.
local list_width = 40
local layout_changing = false

local function task_lists()
  local out = {}
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_is_valid(w) and vim.bo[vim.api.nvim_win_get_buf(w)].filetype == "OverseerList"
      and vim.api.nvim_win_get_width(w) < vim.o.columns then -- shares its row with the output
      table.insert(out, w)
    end
  end
  return out
end

local width_group = vim.api.nvim_create_augroup("task_list_width", { clear = true })
vim.api.nvim_create_autocmd({ "WinNew", "WinClosed", "VimResized" }, {
  group = width_group,
  callback = function()
    layout_changing = true
    vim.schedule(function()
      for _, w in ipairs(task_lists()) do
        if vim.api.nvim_win_get_width(w) ~= list_width then pcall(vim.api.nvim_win_set_width, w, list_width) end
      end
      layout_changing = false
    end)
  end,
})
vim.api.nvim_create_autocmd("WinResized", {
  group = width_group,
  callback = function()
    if layout_changing then return end
    for _, w in ipairs(task_lists()) do -- you dragged the border: keep that width from now on
      if vim.tbl_contains(vim.v.event.windows, w) then list_width = math.max(vim.api.nvim_win_get_width(w), 10) end
    end
  end,
})

local function run_and_show()
  require("overseer").run_task({}, function(task)
    if task then require("overseer").open({ enter = false }) end
  end)
end

return {
  {
    "stevearc/overseer.nvim",
    opts = {
      task_list = { direction = "bottom", max_height = 15, min_height = 10, render = render_task },
      component_aliases = {
        -- overseer's defaults + "unique": running a task again replaces its old
        -- entry in the list (a still-running old one is stopped first) instead of
        -- adding a second line with the same name.
        default = {
          "on_exit_set_status",
          "on_complete_notify",
          { "on_complete_dispose", require_view = { "SUCCESS", "FAILURE" } },
          "unique",
        },
      },
    },
    keys = {
      { "<leader>oo", run_and_show, desc = "Run task (and show progress)" },
      { "<leader>or", function() require("config.zed").restart_last() end, desc = "Rerun last task" },
      { "<leader>oc", function() require("overseer").close() end, desc = "Close task panel" },
      { "<leader>oz", "<cmd>ZedInfo<cr>", desc = "Zed keymap info" },
      { "<C-S-b>", run_and_show, desc = "Run task" },
    },
    init = function()
      -- `q` closes the whole task panel (list + output), from either window
      vim.api.nvim_create_autocmd("FileType", {
        pattern = { "OverseerList", "OverseerOutput" },
        callback = function(ev)
          vim.keymap.set("n", "q", function() require("overseer").close() end, { buffer = ev.buf, desc = "Close task panel" })
          require("config.task_menu").attach(ev.buf) -- right-click / m: restart, stop, copy name …
          if ev.match == "OverseerOutput" then
            require("config.task_jump").attach(ev.buf) -- double-click / Ctrl+click / gf / Enter on file:line
          end
          if ev.match == "OverseerList" then
            vim.keymap.set("n", "K", function() require("config.task_hover").show_at_cursor() end, { buffer = ev.buf, desc = "Show full task name" })
          end
        end,
      })
    end,
  },
  -- VS Code-like scrollbar (drag it with the mouse) in the task panel and every
  -- other window that has more lines than fit; also marks search hits,
  -- diagnostics and git changes like VS Code's overview ruler.
  {
    "dstein64/nvim-scrollview",
    event = "VeryLazy",
    opts = {
      current_only = false,
      base = "right",
      column = 1,
      winblend = 0,
      signs_on_startup = { "diagnostics", "search", "conflicts", "marks" },
      excluded_filetypes = { "snacks_dashboard", "lazy", "mason", "notify", "which_key", "snacks_picker_list", "snacks_picker_input", "snacks_picker_preview" },
    },
    config = function(_, opts)
      require("scrollview").setup(opts)
      -- the default colour (Visual) is nearly invisible on light themes and on diff colours;
      -- use the completion menu's scrollbar colour, which every theme makes visible
      local function colour() vim.api.nvim_set_hl(0, "ScrollView", { link = "PmenuThumb" }) end
      colour()
      vim.api.nvim_create_autocmd("ColorScheme", { callback = colour })
    end,
  },
  -- running/finished task counters in the status line
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      table.insert(opts.sections.lualine_x, 1, { "overseer" })
    end,
  },
  {
    "folke/which-key.nvim",
    -- names for the keys below Alt+r come from the project: "groups" in .sdsingh/tasks.json
    opts = { spec = { { "<M-r>", group = "tasks" } } },
  },
}
