-- Start screen (snacks dashboard): custom name in place of the LazyVim logo
return {
  "folke/snacks.nvim",
  opts = function(_, opts)
    opts.dashboard = opts.dashboard or {}
    opts.dashboard.preset = opts.dashboard.preset or {}
    -- "Setup" entry (Space P) just before Quit
    local keys = opts.dashboard.preset.keys
    if type(keys) == "table" then
      table.insert(keys, math.max(#keys, 1), { icon = " ", key = "P", desc = "Setup", action = ":Setup" })
    end
    opts.dashboard.preset.header = [[
███████╗██████╗ ███████╗██╗███╗   ██╗ ██████╗ ██╗  ██╗
██╔════╝██╔══██╗██╔════╝██║████╗  ██║██╔════╝ ██║  ██║
███████╗██║  ██║███████╗██║██╔██╗ ██║██║  ███╗███████║
╚════██║██║  ██║╚════██║██║██║╚██╗██║██║   ██║██╔══██║
███████║██████╔╝███████║██║██║ ╚████║╚██████╔╝██║  ██║
╚══════╝╚═════╝ ╚══════╝╚═╝╚═╝  ╚═══╝ ╚═════╝ ╚═╝  ╚═╝]]
  end,
}
