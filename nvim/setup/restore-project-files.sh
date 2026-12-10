#!/usr/bin/env bash
# Copy the bundled project-local files (.sdsingh/, .zed/, .envrc) into your cloned projects.
#   bash ~/.config/nvim/setup/restore-project-files.sh [~/Work]
# Run it after cloning the projects. Existing files are kept as *.bak-<date>.
set -euo pipefail
src="$HOME/.config/nvim/setup/project-files"
work="${1:-$HOME/Work}"
[ -d "$src" ] || { echo "Nothing to restore ($src missing)"; exit 0; }
for dir in "$src"/*/; do
  name=$(basename "$dir")
  dest="$work/$name"
  if [ ! -d "$dest/.git" ] && [ ! -f "$dest/.git" ]; then
    echo "skip $name: clone it to $dest first"; continue
  fi
  for f in "$dir".[!.]* "$dir"*; do
    [ -e "$f" ] || continue
    base=$(basename "$f")
    if [ -e "$dest/$base" ]; then mv "$dest/$base" "$dest/$base.bak-$(date +%Y%m%d)"; fi
    cp -r "$f" "$dest/$base"
    echo "restored $name/$base"
  done
  # keep them out of git on this machine only (git's info/exclude)
  exclude="$(git -C "$dest" rev-parse --git-path info/exclude)"
  case "$exclude" in /*) ;; *) exclude="$dest/$exclude" ;; esac
  for pat in /.envrc /.sdsingh/; do
    if [ -e "$dest/${pat#/}" ] && ! grep -qx "$pat" "$exclude" 2>/dev/null; then
      mkdir -p "$(dirname "$exclude")"; echo "$pat" >> "$exclude"
    fi
  done
done
echo "Done. An env file (.envrc / .sdsingh/env.sh) may point to a venv or SDK: create those as the project describes."
