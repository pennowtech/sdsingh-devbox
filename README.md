# sdsingh-devbox

My Neovim + tmux development setup for Ubuntu and WSL2 (also macOS and Windows): editor, git, tasks, AI assistants and terminal, installed with one command.
A setup panel (`Space P`) adapts it to your own projects, keys and accounts.

![Editor with file explorer, code and a finished build task](docs/screenshots/editor.png)

## What you get

- **Everyday keys:** `Ctrl+P` files, `Ctrl+Shift+F` search with match case / whole word / regex and include / exclude, `Ctrl+Shift+B` tasks, `Alt+Z` wrap, right-click menus.
- **Tasks with your own keys:** one `.sdsingh/tasks.json` per project. Existing `.vscode/tasks.json` and Zed `.zed/tasks.json` files work too, and can be imported. A task panel shows the runs.
- **Git:** diff view with stage / discard / *Add to .gitignore* on right-click, branch graph, lazygit, worktrees (opens the right worktree instead of failing).
- **AI:** GitHub Copilot (github.com or Enterprise), Claude Code and Codex, in a chat sidebar and as CLI panels.
- **Project environment:** `.sdsingh/env.sh` or `.envrc` is loaded for everything started from Neovim, so commit hooks find the tools in your venv or SDK.
- **C/C++:** clangd set up for cross-compiler SDKs, CMake presets and git worktrees.
- **Help built in:** `Space h` shows every shortcut in tabs, searchable. It's generated from [KEYMAPS.md](nvim/KEYMAPS.md).
- **tmux:** themes that follow Neovim's, session restore after reboot, pop-up switcher and lazygit, CPU / RAM / weather in the status bar.

| Setup panel (`Space P`) | Diff view with right-click menu |
|---|---|
| ![Setup panel](docs/screenshots/setup-panel.png) | ![Diff view](docs/screenshots/diff-view.png) |
| **Every shortcut (`Space h`)** | **Start screen** |
| ![Help](docs/screenshots/help.png) | ![Start screen](docs/screenshots/dashboard.png) |

## Install

Made for Ubuntu 24.04 (native or WSL2, x86_64 or arm64); macOS and Windows work too. Your terminal needs a [Nerd Font](https://www.nerdfonts.com/); the screenshots use JetBrainsMono Nerd Font.

**Linux, WSL, macOS:**

```sh
git clone https://github.com/pennowtech/sdsingh-devbox.git ~/sdsingh-devbox
bash ~/sdsingh-devbox/install.sh
```

On macOS it uses [Homebrew](https://brew.sh) (install that first) instead of `apt`.

**Windows (without WSL)**, in PowerShell:

```powershell
git clone https://github.com/pennowtech/sdsingh-devbox.git $HOME\sdsingh-devbox
powershell -ExecutionPolicy Bypass -File $HOME\sdsingh-devbox\install.ps1
```

It installs the programs with `winget`, links the Neovim config to `%LOCALAPPDATA%\nvim` and sets up plugins and language servers. tmux and zsh don't exist on Windows; tasks run with Git Bash, so the same task files work.

What it does:

1. Links the configs into place: `~/.config/nvim`, `~/.zshrc`, `~/.p10k.zsh`, `~/.tmux.conf`, lazygit, markdownlint, a few scripts in `~/.local/bin`. Anything already there is moved to `*.bak-<date>` first.
2. Installs Neovim 0.12, lazygit, Node.js, the AI CLIs, tmux plugins, Neovim plugins (pinned in `lazy-lock.json`) and language servers. On Linux it asks for your password once, for `apt`; on macOS it uses Homebrew. It takes about 15 minutes.
3. Sets up the shell: zsh as your login shell, oh-my-zsh with the powerlevel10k prompt, autosuggestions, syntax highlighting, zoxide, fzf and eza. Your own lines and tokens go in `~/.zshrc.local`, which is never part of this repo.

Only want the configs? Run `bash install.sh --config-only` (no downloads) or `--link-only`.

**Updating:** `git pull` in `~/sdsingh-devbox`, then run `bash install.sh --config-only` again (Windows: `install.ps1 -ConfigOnly`). Changes to the configs arrive with the pull, but a new command in `bin/` (such as `nvim-top`) is only linked into `~/.local/bin` by the installer. It's safe to run again; nothing is downloaded with `--config-only`.

**Pushing your own copy:** the installer turns on a git hook in this repo (`.githooks/pre-push`) that scans the commits for secrets (tokens, API keys, private keys) with [gitleaks](https://github.com/gitleaks/gitleaks) before every `git push`, and stops the push if it finds one. The full install also installs gitleaks; on an existing setup add it once with `sudo apt install gitleaks`, `brew install gitleaks` or `winget install Gitleaks.Gitleaks`. A false positive goes in `.gitleaksignore`; `git push --no-verify` skips the check once.

Windows Terminal settings (font, keys that must reach Neovim) and the full walkthrough are in [NEW-MACHINE.md](nvim/setup/NEW-MACHINE.md).

## First steps

| Press | For |
|---|---|
| `Space P` | **Setup panel**: project tasks and keys, environment file, Copilot / Claude / Codex sign-in, default chat, C/C++ compilers, weather city |
| `Space h` | Every shortcut, by topic |
| `Ctrl+Shift+B` | Run a task |
| `Space g g` / `Space g v` | lazygit / diff view of your changes |
| `Space a 1` / `2` / `3` | AI chat with Copilot / Claude Code / Codex |

## Make it yours

Nothing personal lives in the config itself, so you can pull updates without conflicts:

| What | Where |
|---|---|
| Your choices (Copilot host, default chat, compilers, weather …) | `~/.config/sdsingh/settings.json`, written by `Space P` |
| A project's tasks and their keys | `<project>/.sdsingh/tasks.json` |
| A project's environment (venv, SDK) | `<project>/.sdsingh/env.sh` or `<project>/.envrc` |
| Your own shell lines and tokens | `~/.zshrc.local` (only readable by you) |

A project tasks file looks like this. `Space P` creates a commented example, or imports your `.zed` / `.vscode` tasks.

```jsonc
{
  "tasks": [
    { "label": "Build", "command": "cmake --build build -j", "keys": "alt-r b" },
    { "label": "Test", "command": "ctest", "args": ["--output-on-failure"], "cwd": "${workspaceFolder}/build", "keys": "<leader>pt" }
  ],
  "groups": { "alt-r": "tasks" }
}
```

Save the file and the keys change at once. Fields, variables and key styles: [KEYMAPS.md → Project tasks file](nvim/KEYMAPS.md#project-tasks-file-sdsinghtasksjson).

To change the config itself, edit the files in `~/sdsingh-devbox` (that's where the links point), e.g. `nvim/lua/plugins/` for plugins and `nvim/lua/config/keymaps.lua` for keys. See [KEYMAPS.md → Customising](nvim/KEYMAPS.md#customising).

## Layout

```text
install.sh          Linux / WSL / macOS: links everything, then runs nvim/setup/install.sh
install.ps1         Windows (without WSL): winget, Neovim config link, plugins, language servers
nvim/               -> ~/.config/nvim   (Neovim config, KEYMAPS.md, setup/)
shell/              -> ~/.zshrc, ~/.p10k.zsh
tmux/               -> ~/.tmux.conf, ~/.config/tmux/theme-setup.conf
lazygit/            -> ~/.config/lazygit/config.yml
markdownlint/       -> ~/.config/markdownlint/
bin/                -> ~/.local/bin/    (tmux theme picker, switcher, weather, lazygit diffs, clipboard, nvim-top, vscode-top, tmux-restore-session)
docs/screenshots/   the images above
.githooks/pre-push  secret scan (gitleaks) before every git push from this repo
```

## Credits

Based on [LazyVim](https://github.com/LazyVim/LazyVim), then heavily customized for my own needs. It also builds on
[Neovim](https://neovim.io),
[snacks.nvim](https://github.com/folke/snacks.nvim),
[diffview.nvim](https://github.com/sindrets/diffview.nvim),
[overseer.nvim](https://github.com/stevearc/overseer.nvim),
[codecompanion.nvim](https://github.com/olimorris/codecompanion.nvim),
[claudecode.nvim](https://github.com/coder/claudecode.nvim),
[sidekick.nvim](https://github.com/folke/sidekick.nvim),
[nvim-scrollview](https://github.com/dstein64/nvim-scrollview),
[lazygit](https://github.com/jesseduffield/lazygit),
[delta](https://github.com/dandavison/delta),
[tpm](https://github.com/tmux-plugins/tpm) and
[catppuccin/tmux](https://github.com/catppuccin/tmux),
[oh-my-zsh](https://ohmyz.sh) and [powerlevel10k](https://github.com/romkatv/powerlevel10k), with weather from [Open-Meteo](https://open-meteo.com).

## License

[Apache-2.0](LICENSE)
