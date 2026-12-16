-- Which system Neovim runs on, and the few things that differ between them.
--   Linux, macOS, WSL: tasks run with bash.
--   Windows: tasks run with Git Bash when it's installed (so the same task commands work),
--            else with PowerShell.
local M = {}

M.windows = vim.fn.has("win32") == 1
M.mac = vim.fn.has("mac") == 1
M.wsl = vim.fn.has("wsl") == 1
M.linux = not M.windows and not M.mac

local bash_path ---@type string|false|nil
local windows_host ---@type string|nil

--- address of the Windows host for servers running there (Ollama, Magnitude, …): under WSL with
--- NAT networking it's the default gateway (it can change after a reboot); otherwise 127.0.0.1
function M.windows_host()
  if windows_host then return windows_host end
  windows_host = "127.0.0.1"
  if M.wsl then
    local mode = vim.fn.executable("wslinfo") == 1 and vim.trim(vim.fn.system({ "wslinfo", "--networking-mode" })) or "nat"
    if mode ~= "mirrored" then
      local gateway = vim.fn.system({ "ip", "route", "show", "default" }):match("via ([%d%.]+)")
      windows_host = gateway or windows_host
    end
  end
  return windows_host
end

--- bash to run task commands with; on Windows only Git Bash (C:\Windows\System32\bash.exe
--- would run them inside WSL instead)
function M.bash()
  if bash_path ~= nil then return bash_path or nil end
  if not M.windows then
    bash_path = vim.fn.exepath("bash") ~= "" and "bash" or false
    return bash_path or nil
  end
  local candidates = {}
  local git = vim.fn.exepath("git")
  if git ~= "" then -- ...\Git\cmd\git.exe -> ...\Git\bin\bash.exe
    table.insert(candidates, vim.fs.normalize(vim.fs.dirname(vim.fs.dirname(git)) .. "/bin/bash.exe"))
  end
  for _, base in ipairs({ vim.env.ProgramFiles, vim.env["ProgramFiles(x86)"], vim.env.LOCALAPPDATA and (vim.env.LOCALAPPDATA .. "/Programs") }) do
    if base then table.insert(candidates, vim.fs.normalize(base .. "/Git/bin/bash.exe")) end
  end
  for _, c in ipairs(candidates) do
    if vim.uv.fs_stat(c) then
      bash_path = c
      return c
    end
  end
  bash_path = false
end

--- argv that runs a shell command line: bash -c (Linux, macOS, WSL, Git Bash) or PowerShell
---@param cmd string
---@return string[]
function M.shell_cmd(cmd)
  local bash = M.bash()
  if bash then return { bash, "-c", cmd } end
  local ps = vim.fn.exepath("pwsh") ~= "" and "pwsh" or "powershell"
  return { ps, "-NoProfile", "-Command", cmd }
end

--- argv for a command in a terminal that waits for Enter before closing (logins etc.)
---@param cmd string
---@return string[]
function M.shell_cmd_wait(cmd)
  local bash = M.bash()
  if bash then return { bash, "-lc", cmd .. '; echo; read -rp "Press Enter to close" _' } end
  local ps = vim.fn.exepath("pwsh") ~= "" and "pwsh" or "powershell"
  return { ps, "-NoProfile", "-Command", cmd .. '; Write-Host; Read-Host "Press Enter to close"' }
end

--- WSL only: also put text on the Windows clipboard (Neovim's own clipboard covers the rest)
function M.copy_to_windows(text)
  if M.wsl and vim.fn.executable("clip.exe") == 1 then vim.system({ "clip.exe" }, { stdin = text }) end
end

--- the Windows form of a path: as is on Windows, converted under WSL, nil elsewhere
function M.windows_path(file)
  if M.windows then return (file:gsub("/", "\\")) end
  if M.wsl and vim.fn.executable("wslpath") == 1 then return vim.trim(vim.fn.system({ "wslpath", "-w", file })) end
end

return M
