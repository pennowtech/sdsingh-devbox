#!/usr/bin/env bash
# Set up Neovim (LazyVim) + tmux + AI tools on a new Ubuntu / WSL machine.
# Usage (after unpacking the bundle into ~):
#   bash ~/.config/nvim/setup/install.sh            # everything
#   bash ~/.config/nvim/setup/install.sh --config-only   # only configs + shell snippet, no downloads
# Safe to run again: steps that are already done are skipped; files it replaces
# are kept as *.bak-<date>. Guide: ~/.config/nvim/setup/NEW-MACHINE.md
set -uo pipefail
NVIM_VERSION=0.12.2
LAZYGIT_VERSION=0.67.0
NODE_VERSION=26
NVM_VERSION=0.40.3
HERE="$(cd "$(dirname "$0")" && pwd)"
STAMP=$(date +%Y%m%d-%H%M%S)
CONFIG_ONLY=0; [ "${1:-}" = "--config-only" ] && CONFIG_ONLY=1
FAILED=()

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
ok()   { printf '    \033[32m✔\033[0m %s\n' "$*"; }
warn() { printf '    \033[33m!\033[0m %s\n' "$*"; FAILED+=("$*"); }
have() { command -v "$1" >/dev/null 2>&1; }
export PATH="$PATH:/opt/nvim-linux-x86_64/bin:$HOME/.local/bin"
mkdir -p "$HOME/.local/bin"
# Node tools (npm, Copilot, Claude, Codex) also trust the system's certificates, e.g. a company proxy's
[ -f /etc/ssl/certs/ca-certificates.crt ] && export NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt

if [ $CONFIG_ONLY = 0 ]; then
  step "System packages (apt; asks for your password)"
  sudo apt-get update -qq && sudo apt-get install -y -qq \
    git curl wget unzip tar build-essential ripgrep fd-find fzf tmux xclip python3 \
    cmake clangd bat zsh git-delta zoxide eza tree python3-venv >/dev/null && ok "apt packages" || warn "apt install failed"
  have fd || ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
  have bat || ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"

  step "Neovim $NVIM_VERSION -> /opt/nvim-linux-x86_64"
  if have nvim && nvim --version | head -1 | grep -q "v$NVIM_VERSION"; then ok "already installed"
  else
    tmp=$(mktemp -d)
    curl -fsSL -o "$tmp/nvim.tgz" "https://github.com/neovim/neovim/releases/download/v$NVIM_VERSION/nvim-linux-x86_64.tar.gz" \
      && sudo rm -rf /opt/nvim-linux-x86_64 && sudo tar xzf "$tmp/nvim.tgz" -C /opt && ok "installed" || warn "Neovim download failed"
    rm -rf "$tmp"
  fi

  step "lazygit $LAZYGIT_VERSION -> ~/.local/bin"
  if have lazygit; then ok "already installed"
  else
    curl -fsSL "https://github.com/jesseduffield/lazygit/releases/download/v$LAZYGIT_VERSION/lazygit_${LAZYGIT_VERSION}_Linux_x86_64.tar.gz" \
      | tar xz -C "$HOME/.local/bin" lazygit && ok "installed" || warn "lazygit download failed"
  fi

  step "Node.js $NODE_VERSION (via nvm)"
  export NVM_DIR="$HOME/.nvm"
  [ -s "$NVM_DIR/nvm.sh" ] || curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/v$NVM_VERSION/install.sh" | PROFILE=/dev/null bash >/dev/null
  # shellcheck disable=SC1091
  . "$NVM_DIR/nvm.sh" && nvm install "$NODE_VERSION" >/dev/null && nvm alias default "$NODE_VERSION" >/dev/null && ok "node $(node -v)" || warn "node install failed"

  step "AI command-line tools (npm)"
  npm install -g --silent @openai/codex @zed-industries/codex-acp @agentclientprotocol/claude-agent-acp @github/copilot \
    && ok "codex, codex-acp, claude-agent-acp, copilot" || warn "npm install failed"
  if have claude; then ok "claude already installed"
  else
    (curl -fsSL https://claude.ai/install.sh | bash >/dev/null 2>&1) || npm install -g --silent @anthropic-ai/claude-code
    have claude && ok "claude" || warn "Claude Code install failed (see https://docs.claude.com/claude-code)"
  fi
fi

step "Config files"
for f in .tmux.conf .config/tmux/theme-setup.conf .local/bin/tmux-theme .config/lazygit/config.yml .config/markdownlint/.markdownlint-cli2.yaml .local/bin/tmux-switch .local/bin/tmux-weather .local/bin/delta-lazygit; do
  [ -e "$HOME/$f" ] && ok "$f" || warn "$f missing (run install.sh from the repo, or unpack the bundle into ~ first)"
done
chmod +x "$HOME/.local/bin/tmux-switch" "$HOME/.local/bin/tmux-weather" "$HOME/.local/bin/tmux-theme" "$HOME/.local/bin/delta-lazygit" 2>/dev/null

step "Shell: zsh, oh-my-zsh, powerlevel10k"
if grep -q "sdsingh-devbox zsh config" "$HOME/.zshrc" 2>/dev/null; then ok "~/.zshrc is the devbox one"
else warn "~/.zshrc isn't the devbox one: run install.sh from the repo folder (it links it)"; fi
touch "$HOME/.zshrc.local"; chmod 600 "$HOME/.zshrc.local"; ok "~/.zshrc.local (your own lines and tokens)"
if [ $CONFIG_ONLY = 0 ]; then
  ZSH_DIR="$HOME/.oh-my-zsh"; ZSH_CUSTOM_DIR="$ZSH_DIR/custom"
  clone() { [ -d "$2/.git" ] || git clone -q --depth=1 "https://github.com/$1.git" "$2"; }
  clone ohmyzsh/ohmyzsh "$ZSH_DIR" \
    && clone romkatv/powerlevel10k "$ZSH_CUSTOM_DIR/themes/powerlevel10k" \
    && clone zsh-users/zsh-autosuggestions "$ZSH_CUSTOM_DIR/plugins/zsh-autosuggestions" \
    && clone zsh-users/zsh-syntax-highlighting "$ZSH_CUSTOM_DIR/plugins/zsh-syntax-highlighting" \
    && ok "oh-my-zsh, powerlevel10k, zsh-autosuggestions, zsh-syntax-highlighting" || warn "oh-my-zsh download failed"
  zsh_path="$(command -v zsh)"
  if [ -z "$zsh_path" ]; then warn "zsh not installed"
  elif [ "$(getent passwd "$USER" | cut -d: -f7)" = "$zsh_path" ]; then ok "zsh is already your shell"
  elif sudo chsh -s "$zsh_path" "$USER"; then ok "zsh is now your shell (from the next terminal)"
  else warn "could not make zsh your shell; run: chsh -s $zsh_path"; fi
fi

if [ $CONFIG_ONLY = 0 ]; then
  step "tmux plugins"
  [ -d "$HOME/.tmux/plugins/tpm" ] || git clone -q https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
  "$HOME/.tmux/plugins/tpm/bin/install_plugins" >/dev/null && ok "installed" || warn "tmux plugin install failed"

  step "Neovim plugins (exact versions from lazy-lock.json) — takes a few minutes"
  nvim --headless "+Lazy! restore" +qa >/dev/null 2>&1 && ok "plugins" || warn "Lazy restore failed; open nvim and run :Lazy sync"

  step "Neovim language servers / linters (Mason)"
  MASON_TOOLS="clangd clang-format neocmakelsp cmakelang cmakelint lua-language-server stylua shfmt marksman markdownlint-cli2 markdown-toc copilot-language-server tree-sitter-cli"
  # MasonInstall downloads in the background: wait (up to 15 min) until every tool is there
  out=$(MASON_TOOLS="$MASON_TOOLS" nvim --headless "+Lazy! load mason.nvim" "+MasonInstall $MASON_TOOLS" \
    "+lua local r=require('mason-registry') local n=vim.split(vim.env.MASON_TOOLS,' ') local function left() local m={} for _,x in ipairs(n) do if not r.is_installed(x) then m[#m+1]=x end end return m end vim.wait(900000,function() return #left()==0 end,2000) io.stdout:write('MASON_LEFT=['..table.concat(left(),' ')..']')" \
    +qa 2>/dev/null | tr -d '\r' | tail -c 400)
  missing=$(printf '%s' "$out" | sed -n 's/.*MASON_LEFT=\[\([^]]*\)\].*/\1/p')
  if ! printf '%s' "$out" | grep -q 'MASON_LEFT='; then warn "Mason install failed; open nvim and run :Mason"
  elif [ -z "$missing" ]; then ok "Mason tools"
  else warn "Mason tools missing: $missing (open nvim and run :Mason)"; fi
fi

step "Done"
if [ ${#FAILED[@]} -gt 0 ]; then printf '    \033[33mThese need a look:\033[0m\n'; printf '      - %s\n' "${FAILED[@]}"; fi
cat <<'MSG'

    Now do the logins and the Windows side (see NEW-MACHINE.md, steps 4-6):
      exec zsh                       # load the new shell settings
      copilot   then  /login         # GitHub Copilot (Enterprise host: Space P in Neovim first)
      claude                         # log in to Claude Code
      claude setup-token             # token for the Neovim chat -> put it in ~/.zshrc.local
      codex login                    # Codex
      Windows Terminal: merge ~/.config/nvim/setup/windows-terminal.json
MSG
