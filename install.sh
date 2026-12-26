#!/usr/bin/env bash
# sdsingh-devbox installer for Linux (Ubuntu / Debian, WSL) and macOS: links the configs in this
# repo into place, then installs the tools. On Windows (without WSL) use install.ps1 instead.
#   bash install.sh                 # everything (Linux: asks for your password once, for apt;
#                                   #  macOS: uses Homebrew)
#   bash install.sh --config-only   # only link the configs + shell snippet, no downloads
#   bash install.sh --link-only     # only link the configs
# Safe to run again. A file or folder that's already there (and isn't our link) is moved to
# <name>.bak-<date> first, so nothing is lost.
set -uo pipefail
REPO="$(cd "$(dirname "$0")" && pwd)"
STAMP=$(date +%Y%m%d-%H%M%S)

# repo path -> where it goes
LINKS=(
  "nvim:.config/nvim"
  "shell/zshrc:.zshrc"
  "shell/p10k.zsh:.p10k.zsh"
  "tmux/tmux.conf:.tmux.conf"
  "tmux/theme-setup.conf:.config/tmux/theme-setup.conf"
  "lazygit/config.yml:.config/lazygit/config.yml"
  "markdownlint/.markdownlint-cli2.yaml:.config/markdownlint/.markdownlint-cli2.yaml"
  "bin/tmux-theme:.local/bin/tmux-theme"
  "bin/tmux-switch:.local/bin/tmux-switch"
  "bin/tmux-weather:.local/bin/tmux-weather"
  "bin/delta-lazygit:.local/bin/delta-lazygit"
  "bin/clipboard-copy:.local/bin/clipboard-copy"
  "bin/nvim-top:.local/bin/nvim-top"
  "bin/vscode-top:.local/bin/vscode-top"
  "bin/tmux-restore-session:.local/bin/tmux-restore-session"
)
# macOS: lazygit reads its config from ~/Library/Application Support, not ~/.config
[ "$(uname -s)" = Darwin ] && LINKS+=("lazygit/config.yml:Library/Application Support/lazygit/config.yml")

printf '\n\033[1;34m==> Linking configs from %s\033[0m\n' "$REPO"
for pair in "${LINKS[@]}"; do
  src="$REPO/${pair%%:*}"
  dst="$HOME/${pair#*:}"
  if [ "$(readlink "$dst" 2>/dev/null)" = "$src" ]; then
    printf '    \033[32m✔\033[0m ~/%s (already linked)\n' "${pair#*:}"
    continue
  fi
  mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mv "$dst" "$dst.bak-$STAMP"
    printf '    \033[33m!\033[0m ~/%s existed: moved to %s\n' "${pair#*:}" "$(basename "$dst").bak-$STAMP"
  fi
  ln -s "$src" "$dst" && printf '    \033[32m✔\033[0m ~/%s -> %s\n' "${pair#*:}" "${pair%%:*}"
done
chmod +x "$REPO"/bin/* "$REPO"/.githooks/*

# This repo's own git hooks: before a push, gitleaks checks the commits for secrets
if git -C "$REPO" rev-parse --git-dir >/dev/null 2>&1; then
  git -C "$REPO" config core.hooksPath .githooks &&
    printf '    \033[32m✔\033[0m git hooks: secret scan before every push (.githooks/pre-push)\n'
fi

[ "${1:-}" = "--link-only" ] && exit 0
exec bash "$REPO/nvim/setup/install.sh" "$@"
