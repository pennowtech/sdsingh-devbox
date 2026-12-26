# sdsingh-devbox installer for Windows (without WSL). Linux, WSL and macOS: use install.sh.
# In PowerShell, from the repo folder:
#   powershell -ExecutionPolicy Bypass -File .\install.ps1               # everything
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -ConfigOnly   # only link the configs
# Safe to run again: done steps are skipped; a config folder that's already there is renamed
# to <name>.bak-<date> first. Not on Windows: tmux, zsh and the Linux SDK / QEMU tasks.
# Task commands run with Git Bash (installed below), so the same .sdsingh/tasks.json works.
param([switch]$ConfigOnly)

$ErrorActionPreference = 'Continue'
$Repo = $PSScriptRoot
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$script:Failed = @()

function Step($m) { Write-Host "`n==> $m" -ForegroundColor Cyan }
function Ok($m) { Write-Host "    OK  $m" -ForegroundColor Green }
function Warn($m) { Write-Host "    !   $m" -ForegroundColor Yellow; $script:Failed += $m }
function Have($c) { [bool](Get-Command $c -ErrorAction SilentlyContinue) }
function Refresh-Path {
  $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
}

# ---- configs: junctions (folder links that need no admin rights) -------------------------
Step "Linking configs from $Repo"
$links = @(
  @{ Src = "$Repo\nvim"; Dst = "$env:LOCALAPPDATA\nvim" },
  @{ Src = "$Repo\markdownlint"; Dst = "$HOME\.config\markdownlint" }
)
foreach ($l in $links) {
  $item = Get-Item -LiteralPath $l.Dst -Force -ErrorAction SilentlyContinue
  if ($item -and $item.LinkType -eq 'Junction' -and (@($item.Target) -contains $l.Src)) { Ok "$($l.Dst) (already linked)"; continue }
  if ($item) {
    Rename-Item -LiteralPath $l.Dst -NewName ((Split-Path $l.Dst -Leaf) + ".bak-$Stamp")
    Write-Host "    !   $($l.Dst) existed: renamed to .bak-$Stamp" -ForegroundColor Yellow
  }
  New-Item -ItemType Directory -Force -Path (Split-Path $l.Dst) | Out-Null
  New-Item -ItemType Junction -Path $l.Dst -Target $l.Src | Out-Null
  if ($?) { Ok "$($l.Dst) -> $($l.Src)" } else { Warn "could not link $($l.Dst)" }
}
# This repo's own git hooks: before a push, gitleaks checks the commits for secrets
if (Have git) {
  git -C $Repo config core.hooksPath .githooks
  if ($LASTEXITCODE -eq 0) { Ok "git hooks: secret scan before every push (.githooks/pre-push)" }
}
if ($ConfigOnly) { exit 0 }

# ---- tools: winget ------------------------------------------------------------------------
Step "Programs (winget)"
if (-not (Have winget)) {
  Warn "winget is missing: install 'App Installer' from the Microsoft Store, then run this again"
} else {
  $packages = @(
    'Neovim.Neovim', 'Git.Git', 'BurntSushi.ripgrep.MSVC', 'sharkdp.fd', 'junegunn.fzf',
    'JesseDuffield.lazygit', 'OpenJS.NodeJS.LTS', 'Kitware.CMake', 'LLVM.LLVM', 'sharkdp.bat',
    'dandavison.delta', 'ajeetdsouza.zoxide', 'eza-community.eza', 'Python.Python.3.12',
    'DEVCOM.JetBrainsMonoNerdFont', 'Gitleaks.Gitleaks'
  )
  foreach ($id in $packages) {
    winget list --id $id -e --accept-source-agreements *> $null
    if ($LASTEXITCODE -eq 0) { Ok "$id (already installed)"; continue }
    winget install --id $id -e --silent --accept-package-agreements --accept-source-agreements *> $null
    if ($LASTEXITCODE -eq 0) { Ok $id } else { Warn "$id failed (winget install --id $id)" }
  }
  Refresh-Path
}

# ---- AI command-line tools ------------------------------------------------------------------
Step "AI command-line tools (npm)"
if (Have npm) {
  npm install -g --silent @openai/codex @zed-industries/codex-acp @agentclientprotocol/claude-agent-acp @github/copilot @anthropic-ai/claude-code
  if ($LASTEXITCODE -eq 0) { Ok "codex, codex-acp, claude-agent-acp, copilot, claude" } else { Warn "npm install failed" }
} else { Warn "npm not found (Node.js install failed?): open a new terminal and run this again" }

# ---- Neovim plugins and language servers -----------------------------------------------------
if (Have nvim) {
  Step "Neovim plugins (exact versions from lazy-lock.json) - takes a few minutes"
  nvim --headless "+Lazy! restore" +qa *> $null
  if ($LASTEXITCODE -eq 0) { Ok "plugins" } else { Warn "Lazy restore failed; open nvim and run :Lazy sync" }

  Step "Neovim language servers / linters (Mason)"
  $env:MASON_TOOLS = 'clangd clang-format neocmakelsp cmakelang cmakelint lua-language-server stylua shfmt marksman markdownlint-cli2 markdown-toc copilot-language-server tree-sitter-cli'
  $wait = "+lua local r=require('mason-registry') local n=vim.split(vim.env.MASON_TOOLS,' ') local function left() local m={} for _,x in ipairs(n) do if not r.is_installed(x) then m[#m+1]=x end end return m end vim.wait(900000,function() return #left()==0 end,2000) io.stdout:write('MASON_LEFT=['..table.concat(left(),' ')..']')"
  $out = (nvim --headless "+Lazy! load mason.nvim" "+MasonInstall $env:MASON_TOOLS" $wait +qa 2>$null) -join ''
  if ($out -match 'MASON_LEFT=\[([^\]]*)\]') {
    if ($Matches[1].Trim() -eq '') { Ok "Mason tools" } else { Warn "Mason tools missing: $($Matches[1]) (open nvim and run :Mason)" }
  } else { Warn "Mason install failed; open nvim and run :Mason" }
} else { Warn "nvim not found: open a new terminal and run this again" }

# ---- done -------------------------------------------------------------------------------------
Step "Done"
if ($script:Failed.Count -gt 0) {
  Write-Host "    These need a look:" -ForegroundColor Yellow
  $script:Failed | ForEach-Object { Write-Host "      - $_" }
}
Write-Host @"

    Open a NEW terminal (so PATH is updated), then:
      copilot   then  /login         # GitHub Copilot (Enterprise host: Space P in Neovim first)
      claude                         # log in to Claude Code
      claude setup-token             # token for the Neovim chat -> Space P -> Claude token
      codex login                    # Codex
      Windows Terminal: set the font to 'JetBrainsMono Nerd Font' and merge
      nvim\setup\windows-terminal.json (Ctrl+Shift+, opens its settings)
"@
