# >>> dev-setup (neovim + tmux) >>>
# Added by ~/.config/nvim/setup/install.sh. Secrets go in ~/.zshrc.local, never here.
export PATH="$PATH:/opt/nvim-linux-x86_64/bin:$HOME/.local/bin"
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
alias vim="nvim"

# GitHub Enterprise host for the Copilot CLI, from the setup panel (Neovim: Space P → Copilot host)
_sd_host=$(python3 -c 'import json,os;print(json.load(open(os.path.expanduser("~/.config/sdsingh/settings.json"))).get("copilot",{}).get("host",""))' 2>/dev/null)
[ -n "$_sd_host" ] && [ "$_sd_host" != "github.com" ] && export GH_HOST="$_sd_host"
unset _sd_host

# Personal secrets, e.g. the token for Claude Code in the Neovim chat:
#   claude setup-token   ->   echo 'export CLAUDE_CODE_OAUTH_TOKEN=<token>' >> ~/.zshrc.local
[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"

# tmux: `t` = open (or re-attach to) a session for the current folder; `t name` = that session
t() {
  local s="${1:-$(basename "$PWD" | tr '.:' '__')}"
  if [ -n "$TMUX" ]; then
    tmux has-session -t "=$s" 2>/dev/null || tmux new -d -s "$s" -c "$PWD"
    tmux switch-client -t "=$s"
  else
    tmux new -A -s "$s" -c "$PWD"
  fi
}
# <<< dev-setup <<<
