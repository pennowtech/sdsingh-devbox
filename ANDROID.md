# Android (Termux) devbox setup

What's been set up on this phone, in order, and how it differs from the desktop/WSL
original. Two sources:
- `~/termux-style` — [adi1090x/termux-style](https://github.com/adi1090x/termux-style),
  a colour-scheme/font switcher for the Termux app itself (unrelated to the shell tooling below).
- The shell/tmux/lazygit tooling here is adapted from
  [pennowtech/sdsingh-devbox](https://github.com/pennowtech/sdsingh-devbox), a Neovim +
  tmux devbox made for Ubuntu/WSL2/macOS. Only the terminal tooling was brought over —
  **Neovim/LazyVim and the Mason language servers were deliberately skipped** (editor-centric,
  not very useful on a phone keyboard). If that changes later, `pkg install neovim` works fine
  on Termux (aarch64, confirmed available); the devbox's `nvim/` config could be linked in then.

## 1. tmux starts automatically

`~/.zshrc.local` now execs into tmux on every new interactive shell, unless already inside one:

```sh
if [[ -z "$TMUX" && -n "$PS1" ]]; then
  exec tmux new-session -A -s main
fi
```

This attaches to a session named `main`, creating it if it doesn't exist. A new Termux
session therefore always opens inside tmux.

## 2. Shell (`~/.zshrc`)

Replaced with an Android-adapted version of the devbox's `shell/zshrc`. Your previous
`~/.zshrc` is backed up as `~/.zshrc.bak-<timestamp>` (same for `~/.tmux.conf`). Still
oh-my-zsh + powerlevel10k; `~/.p10k.zsh` (your existing prompt config) was left untouched.

What changed from your old `.zshrc`:
- **Plugins**: now `(git zsh-autosuggestions zsh-syntax-highlighting)` — the devbox's set.
  Your old list also had `zoxide`, `autoupdate`, `zsh-autocomplete`; those oh-my-zsh plugins
  are no longer loaded (zoxide is initialized manually instead — see below). The plugin
  files are still on disk under `~/.oh-my-zsh/custom/plugins/`, just unused; add them back
  to the `plugins=(...)` line in `~/.zshrc` any time.
- **`alias ls=lsd`** was dropped in favor of the devbox's `eza`-based aliases (`ls`, `ll`,
  `la`, `tree`, all with icons and git status). `lsd` is still installed — to get it back,
  add `alias ls=lsd` to `~/.zshrc.local` (sourced last, so it wins).
- **Dead desktop-only lines removed**: `/opt/nvim-linux-*` PATH entries, Homebrew shellenv,
  `nvm`/`cargo` sourcing, the GitHub-Enterprise-host lookup (that one reads a
  `~/.config/sdsingh/settings.json` written by the devbox's Neovim setup panel, which isn't
  installed here).
- **fzf integration**: uses `source <(fzf --zsh)` (Termux's fzf 0.76 supports this directly)
  instead of a Debian path (`/usr/share/doc/fzf/examples/...`) that doesn't exist on Termux.
- **`NODE_EXTRA_CA_CERTS`** points at Termux's own CA bundle, `$PREFIX/etc/tls/cert.pem`,
  not `/etc/ssl/certs/ca-certificates.crt` (doesn't exist on Android).
- **Kept as-is**: the `t()` function — `t` opens/attaches a tmux session named after the
  current folder, `t <name>` for an explicit name; it's independent of the `main` auto-start
  session above.

New packages installed via `pkg`: `lazygit`, `eza`, `git-delta`, `fd` (plus `libgit2` as a
lazygit dependency). Already present: `tmux`, `fzf`, `ripgrep`, `bat`, `zoxide`, `tree`,
`nodejs`, `python`.

## 3. tmux (`~/.tmux.conf`, `~/.config/tmux/theme-setup.conf`)

Linked in from the devbox, with the Neovim-specific bits removed:
- Dropped the `vim-tmux-navigator` plugin (needs a Neovim-side counterpart) and reworded the
  pane-navigation comment that referenced it. Pane movement itself (`Prefix h/j/k/l`,
  resizing) is untouched.
- Everything else — prefix `Ctrl+B`, mouse support, vi-style copy mode, popups
  (`Prefix g` lazygit, `Prefix f`/`s` session switcher, `Prefix T` theme picker), catppuccin
  theme, session restore via tmux-resurrect/continuum — is as in the original.
- Plugins installed via tpm (`~/.tmux/plugins/`): `tpm`, `tmux-sensible`, `tmux-yank`,
  `tmux-resurrect`, `tmux-continuum`, `catppuccin/tmux`.
- Default theme is catppuccin-mocha (dark). `Prefix T` opens the live-preview picker to change
  it — its popup width is `90%` (not a fixed column count), so it fits a phone-width terminal.
- **Status bar is minimal on purpose**: just the session name (left) and tmux-continuum's
  autosave indicator (right). Time, weather and CPU/RAM were all removed — see
  "tmux sessions dying" below for why.
- **`Ctrl+b ?`** opens this doc as a popup, rendered with `glow` (`pkg install glow`). This
  replaces tmux's own default `?` (key-bindings list), still reachable via `Prefix :` then
  `list-keys`.

### tmux sessions dying

If tmux (or the whole Termux session) keeps dying, it's almost certainly Android killing the
Termux app under memory/battery pressure, not a config bug. Two contributing factors found and
fixed here:
- `/proc/stat` is permission-denied on this Android version, and the `tmux-cpu` plugin was
  querying several tmux options per refresh, every 5 seconds, each one briefly spawning its own
  tmux client — hundreds of short-lived processes a minute just for a status-bar widget, visible
  in `tmux show-messages`. Fixed by removing the `tmux-cpu` plugin and its status-bar widgets
  entirely, and raising `status-interval` from 5 to 30.
- Broader Android memory pressure (check `free -h` — swap usage near its limit is a bad sign)
  makes the OS more aggressive about killing background apps. From Android Settings, set
  **Settings → Apps → Termux → Battery → Unrestricted**, and avoid swiping Termux out of the
  recent-apps list while a session is running.

## 4. lazygit (`~/.config/lazygit/config.yml`)

Trimmed version of the devbox's config: kept the delta-based diff rendering
(`~/.local/bin/delta-lazygit`, theme-aware — reads the tmux theme when standalone), dropped
`editPreset: nvim-remote` and the `customCommands` that open diffs inside a running Neovim
(none is running here). Run it standalone with `lazygit`, or `Prefix g` inside tmux for the
popup version.

## 5. Helper scripts (`~/.local/bin/`)

Copied from the devbox, one adapted for Android:
- **`clipboard-copy`** — used by tmux's copy-mode (`y`, or mouse drag-select) to copy to the
  system clipboard. Added `termux-clipboard-set` (from the `termux-api` package — already
  installed) as the first choice, ahead of the Windows/macOS/Linux fallbacks that don't apply
  here. Requires the separate **Termux:API** Android app to be installed for the clipboard to
  actually reach Android; without it, the command exists but copying silently does nothing.
- **`tmux-theme`**, **`tmux-switch`**, **`tmux-weather`**, **`delta-lazygit`** — copied
  unchanged; they're plain bash/awk/tmux/fzf/curl/python3, nothing Linux-specific.
  `tmux-weather` prints nothing until a location is set — there's no setup panel here (that
  was a Neovim feature), so set it by hand if wanted:
  `~/.config/sdsingh/settings.json` → `{"weather": {"name": "City", "lat": 0.0, "lon": 0.0}}`.

## Backups made along the way

- `~/.zshrc.bak-20261224-011951` — your oh-my-zsh/p10k zshrc from before this change.
- `~/.tmux.conf.bak-20261224-011951` — wasn't present before (this is the first tmux config
  on this machine), so no backup was needed for it.

## Still flagged, not acted on

`~/termux-style/install.sh` is an untracked, 72 KB file with a large embedded base64 payload
claiming to install an Anthropic Claude binary — unrelated to that repo's actual purpose
(a colour-scheme switcher) and never executed or further inspected. Worth deleting or
reviewing yourself if you don't recognize how it got there.
