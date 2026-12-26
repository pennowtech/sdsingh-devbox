#!/usr/bin/env bash
# Pack this machine's Neovim + tmux setup into one file to copy to another machine.
#   bash ~/.config/nvim/setup/export.sh      ->  ~/dev-setup-YYYYMMDD.tgz
# Contains NO secrets and NO logins (those are redone on the new machine).
set -euo pipefail
cd "$HOME"
out="$HOME/dev-setup-$(date +%Y%m%d).tgz"
files=(
  .config/nvim                                 # Neovim / LazyVim config, KEYMAPS.md, this setup folder
  .config/markdownlint/.markdownlint-cli2.yaml # markdown lint rules
  .config/lazygit/config.yml                   # lazygit settings
  .zshrc                                       # shell config (secrets live in ~/.zshrc.local, not packed)
  .p10k.zsh                                    # powerlevel10k prompt
  .tmux.conf                                   # tmux config
  .config/tmux                                 # tmux theme + status bar, chosen theme
  .local/bin/tmux-theme                        # tmux theme picker (Prefix T)
  .local/bin/tmux-switch                       # tmux pop-up switcher (Prefix s)
  .local/bin/tmux-weather                      # tmux weather
  .local/bin/delta-lazygit                     # lazygit diffs coloured like the theme
  .local/bin/clipboard-copy                    # copy to the system clipboard (tmux, Neovim)
  .local/bin/nvim-top                          # CPU / memory of every running Neovim
  .local/bin/vscode-top                        # CPU / memory / GPU of every VS Code window
  .local/bin/tmux-restore-session              # `t` brings back a closed tmux session
  .local/share/nvim/colorscheme                # last picked theme
  .config/sdsingh/settings.json                # your setup-panel choices (Space P); no secrets
)
# Local, git-ignored files inside your projects (custom .zed tasks / keys, .envrc for commit hooks).
# They go into the bundle under .config/nvim/setup/project-files/<project>/ (not straight into
# ~/Work, so a later `git clone` into an empty folder still works); after cloning the project on
# the new machine run setup/restore-project-files.sh to copy them in.
# Projects whose local, git-ignored files (.sdsingh/, .zed/, .envrc) are bundled too:
# "export": { "projects": ["Work/my-project"] } in ~/.config/sdsingh/settings.json (paths below ~)
mapfile -t projects < <(python3 -c '
import json, re, sys
try:
    s = re.sub(r"^\s*//.*$", "", open(sys.argv[1]).read(), flags=re.M)
    for p in (json.loads(s).get("export") or {}).get("projects") or []: print(p)
except Exception: pass' "${XDG_CONFIG_HOME:-$HOME/.config}/sdsingh/settings.json")
project_files=(.sdsingh .zed .envrc)
present=()
for f in "${files[@]}"; do [ -e "$f" ] && present+=("$f") || echo "skip (missing): $f"; done
transforms=()
for p in "${projects[@]}"; do
  for f in "${project_files[@]}"; do [ -e "$p/$f" ] && present+=("$p/$f"); done
  transforms+=(--transform "s|^$p/|.config/nvim/setup/project-files/$(basename "$p")/|")
done
# -h: the configs may be links into a git checkout (sdsingh-devbox); pack the files themselves
tar czhf "$out" --exclude='.git' --exclude='*.bak-*' "${transforms[@]}" "${present[@]}"
# safety net: refuse to produce a bundle that contains a token
if tar xzOf "$out" 2>/dev/null | grep -aqE 'sk-ant-[A-Za-z0-9_-]{20}|gh[pousr]_[A-Za-z0-9]{30}|eyJ[A-Za-z0-9_-]{30}\.'; then
  rm -f "$out"; echo "ERROR: a secret/token was found in the files; bundle deleted. Remove it and retry." >&2; exit 1
fi
echo "Created $out ($(du -h "$out" | cut -f1))"
echo "Copy it to the new machine's home folder, then run:"
echo "  tar xzf $(basename "$out") -C ~ && bash ~/.config/nvim/setup/install.sh"
