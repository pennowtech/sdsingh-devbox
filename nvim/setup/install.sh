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

if [ $CONFIG_ONLY = 0 ]; then
  step "System packages (apt; asks for your password)"
  sudo apt-get update -qq && sudo apt-get install -y -qq \
    git curl wget unzip tar build-essential ripgrep fd-find fzf tmux xclip python3 \
    cmake clangd bat zsh git-delta >/dev/null && ok "apt packages" || warn "apt install failed"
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

step "Shell (~/.zshrc)"
touch "$HOME/.zshrc"
if grep -q ">>> dev-setup" "$HOME/.zshrc"; then ok "snippet already present"
else
  cp "$HOME/.zshrc" "$HOME/.zshrc.bak-$STAMP"
  printf '\n' >> "$HOME/.zshrc"; cat "$HERE/zshrc-snippet.sh" >> "$HOME/.zshrc"
  ok "snippet added (backup: ~/.zshrc.bak-$STAMP)"
fi
touch "$HOME/.zshrc.local"; chmod 600 "$HOME/.zshrc.local"

if [ $CONFIG_ONLY = 0 ]; then
  step "tmux plugins"
  [ -d "$HOME/.tmux/plugins/tpm" ] || git clone -q https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
  "$HOME/.tmux/plugins/tpm/bin/install_plugins" >/dev/null && ok "installed" || warn "tmux plugin install failed"

  step "Neovim plugins (exact versions from lazy-lock.json) — takes a few minutes"
  nvim --headless "+Lazy! restore" +qa >/dev/null 2>&1 && ok "plugins" || warn "Lazy restore failed; open nvim and run :Lazy sync"

  step "Neovim language servers / linters (Mason)"
  nvim --headless "+MasonInstall clangd clang-format neocmakelsp cmakelang cmakelint lua-language-server stylua shfmt marksman markdownlint-cli2 markdown-toc copilot-language-server tree-sitter-cli" +qa >/dev/null 2>&1 \
    && ok "Mason tools" || warn "Mason install failed; open nvim and run :Mason"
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
