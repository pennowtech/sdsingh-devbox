# Moving this setup to a new machine

How to get the same Neovim (LazyVim), tmux, AI tools and Windows Terminal setup on another PC. The steps below assume Windows 11 with WSL and Ubuntu 24.04; any Ubuntu works the same. For a Mac or for Windows without WSL, see [Other systems](#other-systems-macos-windows).

## Short version

**From GitHub** (recommended; also how anyone else installs it):

```sh
git clone https://github.com/pennowtech/sdsingh-devbox.git ~/sdsingh-devbox
bash ~/sdsingh-devbox/install.sh
```

`install.sh` links the configs into place (existing ones are moved to `*.bak-<date>`), then runs `nvim/setup/install.sh` (steps 3 below). Then do steps 4–7. Your own choices (`~/.config/sdsingh/settings.json`) and your projects' local files aren't in the repo: copy the settings file, and use the bundle below for project files.

**From a bundle** (also carries your settings and projects' local files):

| # | Where | Do |
|---|---|---|
| 1 | **old** machine | `bash ~/.config/nvim/setup/export.sh` → creates `~/dev-setup-<date>.tgz` (≈100 KB) |
| 2 | copy | Put that file in the new machine's home folder (USB, cloud drive, `scp`, or `\\wsl$\Ubuntu-24.04\home\<you>` from Windows Explorer) |
| 3 | **new** machine | `tar xzf ~/dev-setup-*.tgz -C ~ && bash ~/.config/nvim/setup/install.sh` |
| 4 | new machine | Log in to the AI tools ([step 4](#4-log-in)) |
| 5 | Windows | Font and Windows Terminal settings ([step 5](#5-windows-side)) |
| 6 | new machine | Check it works ([step 6](#6-check-it-works)) |
| 7 | new machine | After cloning your projects: `bash ~/.config/nvim/setup/restore-project-files.sh` ([step 7](#7-your-projects-local-files)) |

Steps 3–6 take about 15 minutes, most of it downloads.

> **Company network?** If downloads fail with *"server certificate verification failed"*, your network inspects HTTPS (e.g. Zscaler) and the new Ubuntu doesn't trust its certificate yet. Get the company's root certificates (`.crt` files; IT has them, or copy them from `/usr/local/share/ca-certificates/` on a machine that works), then before installing:
> `sudo cp *.crt /usr/local/share/ca-certificates/ && sudo update-ca-certificates`

If the new machine already has its own `~/.config/nvim` or `~/.tmux.conf`, back them up before step 3, because unpacking overwrites them (the GitHub install moves them aside by itself):
`mv ~/.config/nvim ~/.config/nvim.old; mv ~/.tmux.conf ~/.tmux.conf.old`

---

## 1. What is copied

`export.sh` packs these files, and nothing else:

| File | What it is |
|---|---|
| `~/.config/nvim/` | The whole Neovim config: plugins, keys, themes, `KEYMAPS.md`, `lazy-lock.json` (exact plugin versions), and this `setup/` folder |
| `~/.config/markdownlint/.markdownlint-cli2.yaml` | Markdown lint rules |
| `~/.config/lazygit/config.yml` | lazygit settings |
| `~/.tmux.conf` | tmux keys, mouse, clipboard, session saving |
| `~/.config/tmux/` | tmux theme and status bar (`theme-setup.conf`), the chosen theme (`theme.conf`) |
| `~/.local/bin/tmux-theme` | tmux theme picker (`Ctrl+B T`) |
| `~/.local/bin/tmux-switch` | tmux pop-up switcher (`Ctrl+B s`) |
| `~/.local/bin/tmux-weather` | Weather in the tmux status bar |
| `~/.local/bin/delta-lazygit`, `clipboard-copy` | lazygit diffs in the theme's colours; copy to the system clipboard |
| `~/.local/bin/nvim-top`, `vscode-top` | CPU / memory (and GPU for VS Code) of every running Neovim / VS Code window |
| `~/.local/bin/tmux-restore-session` | Lets `t` bring back a closed tmux session from its saved snapshot |
| `~/.local/share/nvim/colorscheme` | The theme you last picked |
| `~/.zshrc`, `~/.p10k.zsh` | Shell config (oh-my-zsh, powerlevel10k prompt, zoxide, fzf, eza, the `t` command); no secrets: those live in `~/.zshrc.local` |
| `~/.config/sdsingh/settings.json` | Your setup-panel choices (`Space P`): Copilot host, default chat, C/C++ compilers, … No secrets |
| Your projects' `.sdsingh/`, `.zed/` and `.envrc` | Local, git-ignored files: tasks and keys (`.sdsingh/tasks.json`, `.zed/`) and the environment for commit hooks (`.envrc`). Packed as `setup/project-files/<project>/`, **not** into `~/Work` (so cloning still works). List the projects in the settings file: `"export": { "projects": ["Work/my-project"] }` |

Two files in `setup/` are templates, not copied as-is:

| File | What it is |
|---|---|
| `setup/windows-terminal.json` | The Windows Terminal parts to merge by hand ([step 5](#5-windows-side)) |

## 2. What is not copied (and why)

| Not copied | Instead |
|---|---|
| Your `~/.zshrc.local` | Your own shell lines and secrets (tokens). Copy the lines you need by hand; log in again for tokens. |
| Tokens, logins (`~/.claude`, `~/.codex`, `~/.copilot`, Copilot sign-in) | Log in again ([step 4](#4-log-in)). Never copy these folders. |
| Neovim plugins (`~/.local/share/nvim/lazy`) | Re-downloaded at the exact same versions from `lazy-lock.json` |
| Language servers and linters (Mason) | Re-installed by `install.sh` |
| tmux plugins (`~/.tmux/plugins`) | Re-installed by `install.sh` (TPM) |
| Saved tmux sessions, Neovim sessions, chat history | They belong to this machine's folders. Chats stay with your accounts; see the note in [step 6](#6-check-it-works). |
| Programs (Neovim, lazygit, node, …) | Installed by `install.sh` |

## 3. What `install.sh` does

It's safe to run again: finished steps are skipped, and any file it changes is kept as `*.bak-<date>`. It asks for your password once (for `apt`).

| Step | Installs |
|---|---|
| System packages | git, curl, ripgrep, fd, fzf, tmux, xclip, python3, cmake, clangd, bat, delta (side-by-side diffs in lazygit), zsh, zoxide, eza, tree, build tools |
| Neovim | v0.12.2 into `/opt/nvim-linux-x86_64` |
| lazygit | v0.67.0 into `~/.local/bin` |
| Node.js | v26 via nvm (needed by the AI tools and some language servers) |
| AI tools (npm) | `codex`, `codex-acp`, `claude-agent-acp` (Claude in the chat sidebar), `copilot` |
| Claude Code | Official installer, falling back to npm |
| Shell | oh-my-zsh, powerlevel10k, zsh-autosuggestions, zsh-syntax-highlighting; makes zsh your login shell; creates `~/.zshrc.local` (private, for your own lines and tokens) |
| tmux plugins | TPM plus catppuccin, resurrect, continuum, yank, cpu, navigator |
| Neovim plugins | `:Lazy! restore` (versions from `lazy-lock.json`) |
| Mason tools | clangd, clang-format, neocmakelsp, cmakelang, cmakelint, lua-language-server, stylua, shfmt, marksman, markdownlint-cli2, markdown-toc, copilot-language-server, tree-sitter-cli |

Use `install.sh --config-only` to skip all downloads and only set up the shell snippet and check the config files.

At the end it lists anything that failed. You can re-run it, or do that step by hand.

## 4. Log in

Run `exec zsh` first, so the new settings load.

| Tool | Command | Used by |
|---|---|---|
| GitHub Copilot | `copilot`, then type `/login` | Copilot chat (`Space a 1`), Copilot CLI panel (`Space a g`) |
| Copilot completions in Neovim | in Neovim: `:LspCopilotSignIn` | Ghost text, `Tab` to accept |
| Claude Code | `claude` (log in on first start) | Claude Code panel (`Space C c`), CLI panel (`Space a k`) |
| Claude in the chat sidebar | In Neovim: `Space P` → *Claude Code* (runs `claude setup-token`, saves the token to `~/.zshrc.local`), then `exec zsh` | `Space a 2` |
| Codex | `codex login` | `Space a 3`, `Space a x` |

**GitHub Enterprise:** set the host first in Neovim (`Space P` → *Copilot host*, e.g. `mycompany.ghe.com`), then `exec zsh`. The shell snippet sets `GH_HOST` from it, so the Copilot CLI logs in there instead of github.com. The settings panel (`Space P`) shows every login's state and can start each one.

## 5. Windows side

1. **Font:** download [JetBrainsMono Nerd Font](https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip), unzip it, select all the `.ttf` files, then right-click → *Install for all users*.
2. **Windows Terminal:** open its settings file with `Ctrl+Shift+,` and merge in `~/.config/nvim/setup/windows-terminal.json`. To open that file from Windows: `\\wsl$\Ubuntu-24.04\home\<you>\.config\nvim\setup\`.
   - Add its 4 **`actions`** to `"actions"`. They make `Ctrl+Shift+F/H/B/P` reach Neovim.
   - Add its 4 **`keybindings`** to `"keybindings"`.
   - Copy its **`profile`** values (font, size 10.5, line height 1.6, padding) into your Ubuntu profile under `profiles.list`.
3. Restart Windows Terminal.

## 6. Check it works

| Check | Expected |
|---|---|
| `nvim` | Opens LazyVim in the saved theme. `:checkhealth` has no red errors. |
| `Ctrl+Shift+F` in Neovim | Search-in-project opens (if not, see step 5.2) |
| `Space a 1`, `Space a 2`, `Space a 3` | Chat sidebar opens with Copilot / Claude / Codex |
| Open a `.cpp` file in your project | No "unknown type" errors once `compile_commands.json` exists (see the note below) |
| `t` in a project folder | tmux starts, with session name, CPU, RAM, weather and time in the bar |
| `Ctrl+B s` | Switcher pop-up |
| `Ctrl+B g` | lazygit pop-up |

**C/C++ projects:** if you cross-compile with an SDK, add its compilers in `Space P` → *C/C++ compilers* (e.g. `~/.sdk*/**/*-g++`). Install the SDK on the new machine too, and build once so `compile_commands.json` exists.

**Old chats:** Copilot and Claude keep chat history on the machine where it happened. On the new machine `Space a h` only lists chats made there.

## 7. Your projects' local files

Clone your projects first (e.g. `git clone … ~/Work/my-project`), then:

```sh
bash ~/.config/nvim/setup/restore-project-files.sh   # or: … restore-project-files.sh /other/work/folder
```

It copies `.sdsingh/`, `.zed/` and `.envrc` into each cloned project (an existing file is kept as `*.bak-<date>`) and adds `/.envrc` and `/.sdsingh/` to the project's `.git/info/exclude`, so it never shows up in git. Projects that aren't cloned yet are skipped; run it again later.

If `.envrc` activates a venv or SDK (e.g. for the commit hooks), create it the way the project describes, then in Neovim `:ProjectEnv` shows it loaded. Worktrees (`….worktrees/*`) use the main checkout's `.envrc`.

| Check | Expected |
|---|---|
| `Space h` | Help with one tab per topic |
| `Space P` | Setup panel: every line ✓ once logins are done (it can run each login for you) |
| `:ProjectEnv` in the project | Lists `VIRTUAL_ENV` and `PATH` from `.envrc` |
| Commit from lazygit (`Space g g`) | The hooks run (no "command not found") |
| `Space g W` | Your worktrees (after re-creating them with `git worktree add`) |

## Other systems (macOS, Windows)

**macOS:** install [Homebrew](https://brew.sh) first, then the same two commands as above (`git clone …` and `bash ~/sdsingh-devbox/install.sh`). Neovim, lazygit, Node.js, tmux and the rest come from Homebrew instead of `apt`; everything else (configs, zsh, plugins, language servers) is the same. Use any terminal with a Nerd Font (e.g. iTerm2, Ghostty, WezTerm). Skip [step 5](#5-windows-side).

**Windows without WSL**, in PowerShell:

```powershell
git clone https://github.com/pennowtech/sdsingh-devbox.git $HOME\sdsingh-devbox
powershell -ExecutionPolicy Bypass -File $HOME\sdsingh-devbox\install.ps1
```

- Installs with `winget`: Neovim, Git (with Git Bash), ripgrep, fd, fzf, lazygit, Node.js, CMake, LLVM (C compiler for syntax highlighting), bat, delta, zoxide, eza, Python, JetBrainsMono Nerd Font.
- Links the Neovim config to `%LOCALAPPDATA%\nvim` (a folder junction, no admin rights needed); then the AI CLIs (npm), Neovim plugins and language servers, as on Linux.
- **Tasks** run with Git Bash, so `.sdsingh/tasks.json` and `.envrc` files work unchanged (Linux-only commands inside them, like the SDK or QEMU, of course don't).
- **Not on Windows:** tmux and zsh (use Windows Terminal tabs / splits and PowerShell). The Claude token from `Space P` goes into your Windows user environment instead of `~/.zshrc.local`.
- Then [step 4](#4-log-in) (logins) and [step 5](#5-windows-side) (font, Windows Terminal keys).

`install.ps1 -ConfigOnly` only links the config.

## Keeping two machines in sync

With the GitHub install, the configs are links into `~/sdsingh-devbox`, so every change (in Neovim, `Space P`, the tmux theme picker's script) is a change in that git checkout:

```sh
cd ~/sdsingh-devbox && git add -A && git commit -m "…" && git push   # on one machine
cd ~/sdsingh-devbox && git pull                                       # on the other
```

Not in the repo, by design: `~/.config/sdsingh/settings.json` (your choices), the picked tmux theme (`~/.config/tmux/theme.conf`), your projects' local files, and of course `~/.zshrc.local` (your own lines and tokens). Move those with the bundle (`export.sh`) when needed.
