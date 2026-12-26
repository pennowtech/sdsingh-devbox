#!/usr/bin/env bash
# Set up Neovim (LazyVim) + tmux + AI tools on a new machine: Ubuntu / Debian (also in WSL,
# x86_64 or arm64) with apt, or macOS with Homebrew. Windows without WSL: install.ps1 in the repo.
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
current_shell() { # login shell: getent on Linux, dscl on macOS
  if have getent; then getent passwd "$USER" | cut -d: -f7
  else dscl . -read "/Users/$USER" UserShell 2>/dev/null | awk '{print $2}'; fi
}
OS=$(uname -s)
case "$(uname -m)" in
  aarch64 | arm64) NV_ARCH=arm64; LG_ARCH=arm64 ;;
  *) NV_ARCH=x86_64; LG_ARCH=x86_64 ;;
esac
IS_WSL=0; grep -qi microsoft /proc/version 2>/dev/null && IS_WSL=1
export PATH="$PATH:/opt/nvim-linux-$NV_ARCH/bin:$HOME/.local/bin"
[ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"
mkdir -p "$HOME/.local/bin"
# Node tools (npm, Copilot, Claude, Codex) also trust the system's certificates, e.g. a company proxy's
[ -f /etc/ssl/certs/ca-certificates.crt ] && export NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt

if [ $CONFIG_ONLY = 0 ] && [ "$OS" = Darwin ]; then
  step "Homebrew packages (Neovim, lazygit, Node.js, tmux, …)"
  if ! have brew; then
    warn "Homebrew is missing: install it from https://brew.sh, then run this again"
  else
    brew install git wget ripgrep fd fzf tmux neovim lazygit node cmake llvm bat zsh git-delta zoxide eza tree python gitleaks \
      >/dev/null && ok "brew packages (nvim $(nvim --version | head -1 | cut -d' ' -f2))" || warn "brew install failed"
  fi
elif [ $CONFIG_ONLY = 0 ]; then
  step "System packages (apt; asks for your password)"
  if ! have apt-get; then
    warn "no apt: install with your package manager: git curl ripgrep fd fzf tmux xclip cmake clangd bat zsh git-delta zoxide eza tree python3 gitleaks"
  else
    sudo apt-get update -qq && sudo apt-get install -y -qq \
      git curl wget unzip tar build-essential ripgrep fd-find fzf tmux xclip python3 \
      cmake clangd bat zsh git-delta zoxide eza tree python3-venv >/dev/null && ok "apt packages" || warn "apt install failed"
    # secret scanner for the pre-push hook; separate, so a release without it doesn't fail the rest
    have gitleaks || { sudo apt-get install -y -qq gitleaks >/dev/null && ok "gitleaks" ||
      warn "gitleaks not in apt: get it from https://github.com/gitleaks/gitleaks/releases (needed to push this repo)"; }
    have fd || ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
    have bat || ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"
  fi

  step "Neovim $NVIM_VERSION -> /opt/nvim-linux-$NV_ARCH"
  if have nvim && nvim --version | head -1 | grep -q "v$NVIM_VERSION"; then ok "already installed"
  else
    tmp=$(mktemp -d)
    curl -fsSL -o "$tmp/nvim.tgz" "https://github.com/neovim/neovim/releases/download/v$NVIM_VERSION/nvim-linux-$NV_ARCH.tar.gz" \
      && sudo rm -rf "/opt/nvim-linux-$NV_ARCH" && sudo tar xzf "$tmp/nvim.tgz" -C /opt && ok "installed" || warn "Neovim download failed"
    rm -rf "$tmp"
  fi

  step "lazygit $LAZYGIT_VERSION -> ~/.local/bin"
  if have lazygit; then ok "already installed"
  else
    curl -fsSL "https://github.com/jesseduffield/lazygit/releases/download/v$LAZYGIT_VERSION/lazygit_${LAZYGIT_VERSION}_Linux_${LG_ARCH}.tar.gz" \
      | tar xz -C "$HOME/.local/bin" lazygit && ok "installed" || warn "lazygit download failed"
  fi

  step "Node.js $NODE_VERSION (via nvm)"
  export NVM_DIR="$HOME/.nvm"
  [ -s "$NVM_DIR/nvm.sh" ] || curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/v$NVM_VERSION/install.sh" | PROFILE=/dev/null bash >/dev/null
  # shellcheck disable=SC1091
  . "$NVM_DIR/nvm.sh" && nvm install "$NODE_VERSION" >/dev/null && nvm alias default "$NODE_VERSION" >/dev/null && ok "node $(node -v)" || warn "node install failed"
fi

if [ $CONFIG_ONLY = 0 ]; then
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
# commands this repo puts in ~/.local/bin (linked by install.sh, or unpacked from the bundle)
BIN_TOOLS="tmux-theme tmux-switch tmux-weather delta-lazygit clipboard-copy nvim-top vscode-top tmux-restore-session"
for f in .tmux.conf .config/tmux/theme-setup.conf .config/lazygit/config.yml .config/markdownlint/.markdownlint-cli2.yaml $(printf '.local/bin/%s ' $BIN_TOOLS); do
  [ -e "$HOME/$f" ] && ok "$f" || warn "$f missing (run install.sh from the repo, or unpack the bundle into ~ first)"
done
for t in $BIN_TOOLS; do chmod +x "$HOME/.local/bin/$t" 2>/dev/null; done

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
  elif [ "$(current_shell)" = "$zsh_path" ] || { [ "$OS" = Darwin ] && [ "$(current_shell)" = /bin/zsh ]; }; then ok "zsh is already your shell"
  elif { [ "$OS" = Darwin ] && chsh -s "$zsh_path"; } || { [ "$OS" != Darwin ] && sudo chsh -s "$zsh_path" "$USER"; }; then
    ok "zsh is now your shell (from the next terminal)"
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
MSG
[ $IS_WSL = 1 ] && echo "      Windows Terminal: merge ~/.config/nvim/setup/windows-terminal.json"
