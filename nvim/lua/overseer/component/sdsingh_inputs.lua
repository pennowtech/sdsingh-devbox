-- Asks for a task's ${input:…} values (VS Code task inputs) every time it starts: the first run,
-- Restart / Run Again, and the keys. The task is held back, the popups open, then it starts with
-- the values filled in. Esc cancels (a task that never ran is removed from the list again).
-- Added by lua/config/project_tasks.lua to .sdsingh tasks that use ${input:…}.
---@type overseer.ComponentFileDefinition
return {
  desc = "Ask for ${input:…} values before each run",
  serializable = false,
  params = {
    ids = { type = "opaque" },    -- input ids in the order to ask
    specs = { type = "opaque" },  -- id -> input definition
    raw = { type = "opaque" },    -- { cmd, cwd, env } with ${input:…} still in them
    root = { type = "string" },
  },
  constructor = function(params)
    return {
      ready = false, -- values are in: let the next start through
      ran = false,
      on_pre_start = function(self, task)
        if self.ready then
          self.ready = false
          return
        end
        local inputs = require("config.task_inputs")
        local expand = require("config.project_tasks").expand
        inputs.ask(params.ids, params.specs, params.root, function(s) return expand(s, params.root) end, function(values)
          if not values then
            if not self.ran and not task:is_disposed() then task:dispose(true) end
            return
          end
          local raw = params.raw
          task.cmd = require("config.platform").shell_cmd(inputs.substitute(raw.cmd, values))
          task.cwd = inputs.substitute(raw.cwd, values)
          local env = {}
          for k, v in pairs(raw.env or {}) do env[k] = inputs.substitute(v, values) end
          task.env = env
          self.ready = true
          task:start()
        end)
        return false
      end,
      on_start = function(self) self.ran = true end,
    }
  end,
}
