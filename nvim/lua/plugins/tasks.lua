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

local function run_and_show()
  require("overseer").run_task({}, function(task)
    if task then require("overseer").open({ enter = false }) end
  end)
end

return {
  {
    "stevearc/overseer.nvim",
    opts = {
      task_list = { direction = "bottom", max_height = 15, min_height = 10 },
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
