# Neovim Handbook (LazyVim, VS Code style)

> LazyVim on Neovim 0.12, set up to feel like VS Code: VS Code shortcuts, Copilot (github.com or GitHub Enterprise),
> Copilot / Claude Code / Codex sidebars, tasks from `.sdsingh`, `.vscode` and `.zed` with their own keys, clangd for
> cross-compiler SDKs, markdown rendering. Set it up for yourself with `Space P`. ⭐ = added by this config (everything else is a LazyVim default).

## Using this doc

- **Key notation:** `Space f f` means press Space, then f, then f. `Ctrl+Shift+F` means hold Ctrl+Shift and press F.
  `Space` is the **leader** key (written `<leader>` in config files).
- **Quickest of all, inside Neovim: press `Space h`** ⭐. Every shortcut in this doc, one tab per section (Git, Tasks, AI …). Switch tabs with `Tab` / `Shift+Tab` (or `l` / `h`, the arrow keys, or click a tab). `/` searches every tab at once: type a few letters (`git`, `task`, `compare`, `Ctrl+P` …) and a preview shows below. **`Enter` (or double-click) runs the selected shortcut** in the window you came from (the red line at the bottom says so); rows that only work in a panel, with the mouse or in another mode can't run and say so. `o` / `Ctrl+O` opens this doc at that row in its own tab (`q` closes it). `q` or `Esc` closes the help. It reopens on the tab you last used.
- **Fastest way to find something:** look in [How do I…?](#how-do-i) below, then follow the link.
- **Inside Neovim:** open this file with `Space f c` → `KEYMAPS.md`.
  `Space s s` lists all headings, `gd` on a link jumps to that section, `/text` searches, `Space u m` toggles pretty rendering.
- **Forgot a key while editing?** Press `Space` and wait: a menu shows every key. `Space s k` searches all keymaps.

---

## How do I…?

| I want to… | Press | More |
|---|---|---|
| **Files and search** | | |
| see every shortcut, by category | `Space h`, `Tab` to switch tabs, `/` to search | [Using this doc](#using-this-doc) |
| open a file by name | `Ctrl+P` or `Space Space` | [Find and search](#find-and-search) |
| show / hide the file tree | `Ctrl+E` or `Space e` | [File explorer](#file-explorer) |
| rename a file or folder | right-click it in the file tree (or in the file) → *Rename File…*, or `r` in the tree | [Copy paths and right-click](#copy-paths-and-right-click) |
| find text in this file | `Ctrl+F` | [VS Code shortcuts](#vs-code-shortcuts) |
| find text in all files | `Ctrl+Shift+F` or `Space /` | [Find and search](#find-and-search) |
| search only `*.cpp` / skip tests / match case / whole word / regex | `Ctrl+Shift+F` or `Space /`, then `Alt+F` / `Alt+E` / `Alt+C` / `Alt+W` / `Alt+R` | [Search options](#search-options) |
| replace in this file / all files | `Ctrl+H` / `Ctrl+Shift+H` | [VS Code shortcuts](#vs-code-shortcuts) |
| switch to another open file | `Shift+H` / `Shift+L`, or `Space ,` | [Buffers](#buffers) |
| close the current file | `Space b d` | [Buffers](#buffers) |
| run any command by name | `Ctrl+Shift+P` | [VS Code shortcuts](#vs-code-shortcuts) |
| copy a file's relative / full path | `Space f y` / `Space f Y`, or right-click | [Copy paths and right-click](#copy-paths-and-right-click) |
| see a cut-off file name in the explorer or diff view | rest the mouse on it | [File explorer](#file-explorer) |
| **Code** | | |
| go to definition | `Ctrl+Click`, `F12` or `g d` | [LSP and code](#lsp-and-code) |
| find references | `Shift+F12` or `g r` | [LSP and code](#lsp-and-code) |
| go back after jumping | `Alt+Left` or `Ctrl+O` | [VS Code shortcuts](#vs-code-shortcuts) |
| rename a symbol | `F2` or `Space c r` | [LSP and code](#lsp-and-code) |
| format the file | `Shift+Alt+F` or `Space c f` | [LSP and code](#lsp-and-code) |
| comment / uncomment | `g c c` (line), `g c` (selection) | [Editing](#editing) |
| switch header / source (C++) | `Space c h` | [C and C++](#c-and-c) |
| see the outline of the file | `Space c s` | [LSP and code](#lsp-and-code) |
| **Errors and warnings** | | |
| apply a "(fix available)" fix | cursor on line → `Space c a` → "Fix…" | [Diagnostics](#diagnostics) |
| read the full error message | `Space c d` | [Diagnostics](#diagnostics) |
| jump to next error / warning | `] e` / `] w` (any: `] d`) | [Diagnostics](#diagnostics) |
| show fewer warnings | `Space u v` (cycles levels) | [Diagnostics](#diagnostics) |
| hide all diagnostics | `Space u d` | [Diagnostics](#diagnostics) |
| list all problems | `Space x x` | [Diagnostics](#diagnostics) |
| **Git** | | |
| open lazygit | `Space g g` | [Git](#git) |
| see a lazygit file / commit diff side by side | `X` in lazygit, `q` to return | [Git](#git) |
| see / undo a changed block | `Space g h p` / `Space g h r` | [Git](#git) |
| blame the current line | `Space g b` | [Git](#git) |
| see the branch tree | `Space g t` | [Git history and branches](#git-history-and-branches) |
| compare two commits | `Space g t` → select both (`V`) → `Enter` | [Git history and branches](#git-history-and-branches) |
| copy a branch / hash / message, reset, rebase, edit a commit message | `Space g t` → right-click a commit (or `m`) | [Branch tree right-click menu](#branch-tree-right-click-menu) |
| compare two branches | `Space g c` | [Git history and branches](#git-history-and-branches) |
| compare two commits / branches in lazygit | `v` select 2 commits → `X`, or `W` on one then move to the other | [Comparing two commits or branches](#comparing-two-commits-or-branches) |
| squash my unpushed commits into one | `git reset --soft origin/main`, then commit; or in lazygit `4` → `v` → `s` | [Squash commits into one](#squash-commits-into-one) |
| switch branch | `Space g w`, or **click the branch name** in the status bar | [Git history and branches](#git-history-and-branches) |
| see a file's history | `Space g H` | [Git history and branches](#git-history-and-branches) |
| review all my changes | `Space g v` | [Git history and branches](#git-history-and-branches) |
| see my changed files in the sidebar and stage / commit them, like VS Code's Source Control | `Ctrl+Shift+G` or `Space g e`, or click **Source Control** above the file tree | [Source Control sidebar](#source-control-sidebar) |
| switch to a branch that's open in another worktree | `Space g w` → pick it → *Switch this Neovim* (or `Space g W`) | [Worktrees](#worktrees) |
| stage / unstage a file in the diff view | right-click it → *Stage File* (or `-`) | [Diff view right-click menu](#diff-view-right-click-menu) |
| ignore a file in git | right-click it (explorer or diff view) → *Add to .gitignore* | [Diff view right-click menu](#diff-view-right-click-menu) |
| set up tasks, AI logins, project environment | `Space P` | [Setup panel](#setup-panel) |
| give a task its own shortcut key | `"keys": "alt-r b"` in `.sdsingh/tasks.json` | [Project tasks file](#project-tasks-file-sdsinghtasksjson) |
| fix "commit fails, need to source the environment" | put the `source …` line in the project's `.envrc` | [Commit hooks need an environment](#commit-hooks-need-an-environment-venv-sdk-) |
| **Tasks (build, run, test)** | | |
| run a task | `Ctrl+Shift+B` or `Space o o` | [Tasks](#tasks) |
| run a Zed-keymap task | `Alt+r` then e.g. `s b` (build) | [Zed keymaps](#zed-keymaps) |
| see task progress / output | status line, or `Space o w` | [Tasks](#tasks) |
| hide / show the task panel (tasks keep running) | `Space o w` (or `q` in it) | [Tasks](#tasks) |
| close the task panel | `q` in the panel, or `Space o c` | [Tasks](#tasks) |
| stop a running task | `Space o w` → select → `Enter` → stop | [Tasks](#tasks) |
| know what happens to tasks when I quit | they're all stopped | [Tasks](#tasks) |
| rerun the last task | `Space o r` | [Tasks](#tasks) |
| see what a variable / function is | rest the mouse on it (or `K`) | [LSP and code](#lsp-and-code) |
| see a task's full name | hover it with the mouse, or `K` on it | [Tasks](#tasks) |
| stop / restart a task, copy its name | right-click it in the task panel (or `m`) | [Tasks](#tasks) |
| open a build error's file | double-click / `Ctrl+click` the `file:line` in the task output or a terminal | [Tasks](#tasks) |
| scroll a long list fast | drag the scrollbar on its right edge | [Tasks](#tasks) |
| **AI** | | |
| switch Copilot suggestions on / off (off at start: saves ~300 MB) | `Space a c` | [Copilot completions](#copilot-completions) |
| accept a Copilot suggestion | `Tab` | [Copilot completions](#copilot-completions) |
| chat with Copilot in a sidebar | `Space a 1` | [Chat walkthrough](#chat-walkthrough) |
| chat with Claude Code / Codex | `Space a 2` / `Space a 3` | [Chat walkthrough](#chat-walkthrough) |
| chat with my own / local models (Ollama, Magnitude, …) | `Space a 4` (OpenCode) | [Local models in the chat](#local-models-in-the-chat-opencode) |
| accept / reject an AI edit (chat) | `g 2` / `g 3` (`g v` to view diff) | [Chat walkthrough](#chat-walkthrough) |
| change the AI model in an open chat | `g a` in the chat (normal mode) → the same agent → the model | [Chat sidebar keys](#chat-sidebar-keys) |
| see how much Copilot I have left (premium requests, reset date) | `Space a q` | [Chat sidebar keys](#chat-sidebar-keys) |
| see my Claude usage | `\usage` in a Claude chat (`Space a 2`), or `/usage` in `Space C c` | [Chat sidebar keys](#chat-sidebar-keys) |
| hide / close the chat | `Space a o` / `Ctrl+C` in chat | [Chat walkthrough](#chat-walkthrough) |
| get back an earlier chat (after restarting Neovim) | `Space a h` (chat) · `Space C r` (Claude Code panel) · `Space a r` (CLI panel) | [Getting old chats back](#getting-old-chats-back) |
| use Claude Code with real diffs | `Space C c` | [Claude Code panel](#claude-code-panel) |
| run Codex / Copilot CLI in a panel | `Space a x` / `Space a g` | [CLI agents panel](#cli-agents-panel) |
| **Markdown** | | |
| toggle pretty rendering | `Space u m` | [Markdown](#markdown) |
| preview in the browser (also mermaid diagrams) | `Space c p` | [Markdown](#markdown) |
| **Layout and UI** | | |
| open a terminal | `Ctrl+/` | [Terminal and sessions](#terminal-and-sessions) |
| keep terminals / Neovim running after closing the window (tmux) | `t` in a shell | [tmux](#tmux) |
| split the terminal / move between panes (tmux) | `Ctrl+B \|`, `Ctrl+B -`, `Ctrl+H/J/K/L` | [tmux](#tmux) |
| list and switch tmux sessions / windows / panes | `Ctrl+B s` (pop-up) | [tmux](#tmux) |
| change the tmux theme | `Ctrl+B T` | [tmux](#tmux) |
| split the window | `Space -` (below) / `Space \|` (right) | [Windows](#windows) |
| move between windows | `Ctrl+W h`, `Ctrl+J/K/L` | [Windows](#windows) |
| maximise a window | `Space w m` | [Windows](#windows) |
| wrap long lines (editor or diff view) | `Alt+Z` or `Space u w` | [UI toggles](#ui-toggles) |
| change the colour theme (live preview) | `Space u C` | [Themes](#themes) |
| restore last session | `Space q s` | [Terminal and sessions](#terminal-and-sessions) |
| **Setup** | | |
| install / update plugins | `Space l` | [Essentials](#essentials) |
| turn on a LazyVim extra | `:LazyExtras` → `x` | [Customising](#customising) |
| find which file configures what | — | [Config files](#config-files) |
| something doesn't work | — | [Troubleshooting](#troubleshooting) |
| set this up on another machine | `bash ~/.config/nvim/setup/export.sh` | [setup/NEW-MACHINE.md](setup/NEW-MACHINE.md) |

---

## Contents

1. [VS Code shortcuts](#vs-code-shortcuts)
2. [Essentials](#essentials)
3. [Moving around](#moving-around): [windows](#windows), [buffers](#buffers), [tabs](#tabs)
4. [Find and search](#find-and-search)
5. [File explorer](#file-explorer), [copy paths and right-click](#copy-paths-and-right-click)
6. [Editing](#editing)
7. [Motions and jumps](#motions-and-jumps)
8. [LSP and code](#lsp-and-code)
9. [Diagnostics](#diagnostics)
10. [Git](#git), [Source Control sidebar](#source-control-sidebar), [squash commits](#squash-commits-into-one), [history and branches](#git-history-and-branches)
11. [Tasks](#tasks) and [Zed keymaps](#zed-keymaps)
12. [C and C++](#c-and-c)
13. [AI](#ai): [completions](#copilot-completions), [chat walkthrough](#chat-walkthrough), [old chats](#getting-old-chats-back), [chat keys](#chat-sidebar-keys), [Claude Code](#claude-code-panel), [CLI agents](#cli-agents-panel)
14. [Markdown](#markdown)
15. [Themes](#themes)
16. [UI toggles](#ui-toggles)
17. [Terminal and sessions](#terminal-and-sessions), [tmux](#tmux)
18. [Completion menu](#completion-menu)
19. [Troubleshooting](#troubleshooting)
20. [Config files](#config-files)
21. [Customising](#customising)

---

## VS Code shortcuts

| Key | Does | Note |
|---|---|---|
| `Ctrl+P` | Quick open (files) ⭐ | |
| `Ctrl+Shift+P` | Command palette ⭐ | ¹ |
| `Ctrl+E` | Toggle file explorer ⭐ | |
| `Ctrl+Shift+E` | Explorer in the sidebar ⭐ | ¹ |
| `Ctrl+Shift+G` | Source Control (your git changes) in the sidebar ⭐ | ¹ |
| `Ctrl+F` | Find in file ⭐ | |
| `Ctrl+H` | Replace in file ⭐ | window-left is now `Ctrl+W h` |
| `Alt+Z` | Toggle line wrap (in a diff: both sides together) ⭐ | |
| `Ctrl+Shift+F` | Find in files (in visual mode: the selected text) ⭐ | ¹ |
| `Ctrl+Shift+H` | Replace in files (in visual mode: the selected text) ⭐ | ¹ |
| `Ctrl+Shift+B` | Run a task ⭐ | ¹ |
| `Shift+Alt+F` | Format document / selection ⭐ | |
| `F2` | Rename symbol, with live preview ⭐ | |
| `Ctrl+Click` | Go to definition ⭐ | |
| `F12` / `Shift+F12` | Go to definition / find references ⭐ | ² |
| `Alt+Left` / `Alt+Right` | Navigate back / forward ⭐ | |
| `Ctrl+A` | Select all ⭐ | |
| `Ctrl+S` | Save | |
| `Ctrl+/` | Toggle terminal | VS Code: Ctrl+` |
| `g c c` / `g c` | Toggle comment (line / selection) | VS Code: Ctrl+/ |
| `Space c s` | Outline sidebar | |
| `Space g g` | lazygit | |

¹ Needs the Windows Terminal setup (already done; restart Windows Terminal once). See [Troubleshooting](#troubleshooting).
² If F12 acts like End, your laptop sends End. See [Troubleshooting](#troubleshooting).

---

## Essentials

| Key | Does |
|---|---|
| `Space h` | **Help: every shortcut in tabs by category (`Tab` switches, `/` searches, `Enter` runs the selected one, `o` opens the handbook)** ⭐ |
| `Space P`, `:Setup`, or `P` on the start screen | **Setup panel**: project tasks + keys, project environment, Copilot / Claude / Codex sign-in, settings ⭐ |
| `Space Space` | Find files |
| `Space /` | Search text in project (`Alt+C` case · `Alt+W` word · `Alt+R` regex) |
| `Space ,` | Switch between open files |
| `Space e` | File explorer |
| `Space :` | Command history |
| `Ctrl+S` | Save |
| `Space q q` | Quit everything |
| `Space l` | Lazy (plugin manager): `S` sync, `U` update, `q` close |
| `:LazyExtras` | Turn optional extras on/off (`x` on an entry) |
| `Space c m` | Mason (install language servers, formatters, linters) |
| `Esc` | Clear search highlight |

---

## Moving around

### Windows

| Key | Does |
|---|---|
| `Ctrl+W h` | Go to left window (`Ctrl+H` is Replace ⭐) |
| `Ctrl+J` / `Ctrl+K` / `Ctrl+L` | Go to lower / upper / right window |
| `Ctrl+Up` / `Ctrl+Down` | Taller / shorter |
| `Ctrl+Left` / `Ctrl+Right` | Narrower / wider |
| `Space -` | Split below |
| `Space \|` | Split right |
| `Space w d` | Close window |
| `Space w m` | Maximise / restore (zoom) |
| `Space w` | Menu with every window command |

**Resize with the mouse:** drag the line between two windows. This works for every panel: tasks, terminal, AI chat, Claude Code, CLI agents and the explorer. For a bottom panel, drag the line just above it. Inside the task panel you can also drag the line between the task list and its output. The new size lasts until you close the panel; it opens at its default size next time.

### Buffers

A *buffer* is an open file (a tab in VS Code's tab bar).

| Key | Does |
|---|---|
| `Space ,` | **List all open files** (tabs): type to filter, `Enter` to open, `Ctrl+X` to close the highlighted one |
| `Shift+H` / `Shift+L` | Previous / next buffer |
| `[ b` / `] b` | Previous / next buffer |
| `[ B` / `] B` | Move buffer left / right in the tab bar |
| `Space b b` | Back to the last buffer |
| `Space b d` | Close buffer (keeps window layout) |
| `Space b D` | Close buffer and its window |
| `Space b o` | Close all other buffers |
| `Space b p` / `Space b P` | Pin buffer / close all unpinned |
| `Space b l` / `Space b r` | Close buffers to the left / right |
| `Space b j` | Pick a buffer by letter |

### Tabs

Tabs are separate window layouts (rarely needed).

| Key | Does |
|---|---|
| `Space Tab Tab` | New tab; the file explorer and task panel come along if they were open ⭐ |
| `Space Tab ]` / `Space Tab [` | Next / previous tab |
| `Space Tab d` | Close tab |
| `Space Tab o` | Close other tabs |

---

## Find and search

| Key | Does |
|---|---|
| `Ctrl+P`, `Space Space`, `Space f f` | Find files ⭐ |
| `Space f g` | Find git-tracked files |
| `Space f r` | Recent files |
| `Space f c` | Find a file in the Neovim config |
| `Space f n` | New file |
| `Ctrl+F`, `Space s b` | Find in this file ⭐ |
| `Ctrl+Shift+F` | Find in all files, VS Code style: match case, whole word, regex, files to include / exclude ([below](#search-options)) ⭐ |
| `Space /`, `Space s g` | Find in all files from the project root, with the same options as `Ctrl+Shift+F` (`Alt+C` case, `Alt+W` word, `Alt+R` regex, `Alt+F` / `Alt+E` files) ⭐ |
| `Space s w` | Search word under cursor (or selection) |
| `Ctrl+H` / `Ctrl+Shift+H`, `Space s r` | Replace in file / project (grug-far) ⭐ |
| `Space s s` / `Space s S` | Symbols in file / workspace |
| `Space s d` | Diagnostics list |
| `Space s k` | Search keymaps |
| `Space s h` | Search help |
| `Ctrl+Shift+P`, `Space s C` | Commands ⭐ |
| `Space s m` / `Space s j` | Marks / jump list |
| `Space s u` | Undo history |
| `Space s R` | Reopen the last search |
| `Space s t` | TODO / FIXME comments |
| `Space n` | Notification history: type to filter; long messages wrap, shown as plain text ⭐ |

**Inside any picker:** `Ctrl+J`/`Ctrl+K` move · `Enter` open · `Ctrl+V`/`Ctrl+S` open in vertical/horizontal split · `Ctrl+Q` send results to quickfix list · `Alt+H` show hidden files · `Alt+I` show ignored files · `Esc` close.

### Search options

In `Ctrl+Shift+F`, `Space /`, `Space s g` (project root) and `Space s G` (current folder) ⭐; `Ctrl+Shift+F` with text selected searches for the selection. The icons at the right of the search box show what's on: `Aa` `ab|` `.*`; the title shows the file filters.

| Key | Like VS Code's | Does |
|---|---|---|
| `Alt+C` | Match Case | Exact upper / lower case. When off, lower-case text matches any case, and text with a capital letter matches exactly. |
| `Alt+W` | Match Whole Word | `log` no longer matches inside `dialog` or `logger` |
| `Alt+R` | Use Regular Expression | Off: the text is searched literally. On: `get.*Name` is a pattern. |
| `Alt+F` | files to include | e.g. `*.cpp, *.h` or a folder `src/ui` (comma-separated). Empty = all files. |
| `Alt+E` | files to exclude | e.g. `test, *.qml`. A plain name means *that folder*. |
| `Alt+H` / `Alt+I` | — | Also search hidden / git-ignored files |

Your choices stay for the next search until Neovim quits. Advanced: type `text -- <ripgrep options>` in the box, e.g. `init -- -t cpp`.

**Replace (grug-far) panel:** type the search, the replacement and an optional files filter in the fields; results update live. `\ r` replaces all, `\ l` applies just the current line, `\ c` closes, `g ?` help (`\` is the local leader key).

---

## File explorer

| Key | Does |
|---|---|
| `Ctrl+E`, `Space e` | Toggle explorer ⭐ |
| `Space E` | Explorer at the current working directory |
| Rest the mouse on a file / folder | Tooltip with its full name and path ⭐ |
| Right-click a file | Copy paths, **Rename File…**, **Add to .gitignore**, … (see below) ⭐ |
| Click **Source Control** in the tab bar above the files | Switch the sidebar to your git changes ([Source Control sidebar](#source-control-sidebar)); click **Explorer** to come back ⭐ |
| `H` / `I` inside the explorer | Hide / show dot files (`.vscode`, `.zed`, `.sdsingh` …) / git-ignored files (`.envrc`, `build/`, shown dimmed). Both are shown by default, like VS Code ⭐ |

**Full file name** ⭐: rest the mouse on a file or folder for a tooltip with its full name and path (handy when names are cut off).

**Inside the explorer:** `/` search (the box at the bottom) · `a` add file (end with `/` for a folder) · `d` delete · `r` rename · `c` copy · `m` move · `y` copy path · `p` paste · `H` hide / show dot files · `I` hide / show ignored files · `h`/`l` collapse/expand · `Enter` open · `?` help.

### Copy paths and right-click

| Where | How | Gives |
|---|---|---|
| anywhere | `Space f y` / `Space f Y` | relative path (from the project root) / full path ⭐ |
| file or explorer | **right-click** → Copy Relative Path / Copy Path / Copy File Name / Copy Windows Path / **Rename File…** / **Add to .gitignore** | the file under the mouse ⭐ |
| diff view / file history | **right-click** (or `Space f y` / `Space f Y`) in the file list or either diff pane | the real file: the row under the mouse in the list, else the file being compared (not the `diffview://` name) ⭐ |
| tab bar | **right-click a tab** → menu: copy paths, rename file, reveal in explorer, file history, pin, close, close others | that tab's file ⭐ |
| tab bar | **middle-click** a tab | close it ⭐ |

Paths go to the Windows clipboard, so you can paste them anywhere. The *Windows path* looks like `\\wsl.localhost\Ubuntu-24.04\home\…`, which you can paste into Explorer.
Right-click on a tab used to close the file; it now opens the menu.

**Rename File…** asks for the new name (in the explorer: of the file or folder you right-clicked; in an editor: of that file). Open buffers switch to the new name, and the language server is told, so it can update `#include`s / imports where it supports that. In the explorer, `r` does the same from the keyboard.

---

## Editing

| Key | Mode | Does |
|---|---|---|
| `Alt+J` / `Alt+K` | normal, insert, visual | Move line(s) down / up |
| `<` / `>` | visual | Indent, keeping the selection |
| `g c c` | normal | Toggle comment on the line |
| `g c` + motion | normal, visual | Toggle comment (e.g. `g c i p` = paragraph) |
| `g c o` / `g c O` | normal | New comment below / above |
| `Ctrl+A` | any | Select all ⭐ |
| `u` / `Ctrl+R` | normal | Undo / redo |
| `Space .` | normal | Scratch buffer |
| `g x` | normal | Open the URL / file under the cursor |

Brackets and quotes close automatically.

---

## Motions and jumps

### Flash: jump anywhere

| Key | Does |
|---|---|
| `s` | Type 1–2 characters, then the label that appears |
| `S` | Select a whole code block (function, if, …) |
| `r` (after `y`, `d`, `c`) | Act on a far-away spot, e.g. `y r` |

### Text objects: use after `v`, `d`, `c`, `y`

`a` = around, `i` = inside. Example: `d i f` deletes a function body, `v a a` selects an argument.

| Object | Meaning |
|---|---|
| `f` | function |
| `c` | class |
| `o` | block / loop / if |
| `a` | argument |
| `u` | function call |
| `t` | HTML tag |
| `g` | whole file |
| `h` | git change (hunk) |

### `[` and `]` jumps

| Key | Jumps to the previous / next… |
|---|---|
| `[ d` / `] d` | diagnostic |
| `[ e` / `] e` | error |
| `[ w` / `] w` | warning |
| `[ h` / `] h` | git change |
| `[ q` / `] q` | quickfix item |
| `[ t` / `] t` | TODO comment |
| `[ f` / `] f` | function start |
| `[ c` / `] c` | class start |
| `[ [` / `] ]` | use of the word under the cursor |

---

## LSP and code

| Key | Does |
|---|---|
| `g d`, `F12`, `Ctrl+Click` | Go to definition ⭐. Right after opening a project, a function defined in another `.cpp` may first land on its declaration until clangd has indexed the project (see the bottom-right progress) |
| Rest the mouse on a variable / function / type | **Popup with its details** (declaration, type, parameters, doc comment) and any error or warning at that spot; moving away closes it ⭐ |
| `g r`, `Shift+F12` | Find references ⭐ |
| `g I` | Go to implementation |
| `g y` | Go to type definition |
| `g D` | Go to declaration |
| `Alt+Left`, `Ctrl+O` | Go back ⭐ |
| `K` | Hover documentation (press again to scroll into it) |
| `g K`, `Ctrl+K` (insert) | Function signature help |
| `Space c a` | **Code actions and quick fixes** |
| `Space c A` | Source actions (e.g. organise includes) |
| `F2`, `Space c r` | Rename symbol ⭐ |
| `Space c R` | Rename file |
| `Shift+Alt+F`, `Space c f` | Format ⭐ |
| `Space c s` | Outline sidebar |
| `Space c d` | Show full diagnostic for this line |
| `Space c l` | Language server info |

---

## Diagnostics

Diagnostics are the errors, warnings and hints shown next to code.

### Fix "(fix available)" problems

clangd / clang-tidy add **(fix available)** when they can fix the problem for you.

1. Put the cursor on the line. `] d` jumps to the next diagnostic, `] e` to the next error.
2. Press `Space c a` and choose the entry starting with **Fix** or **Apply fix**, then `Enter`.
3. If the message is cut off, `Space c d` shows all of it.

### Show fewer diagnostics

| Key | Does |
|---|---|
| `Space u v` | Cycle level: all → warnings and errors → errors only → hidden (errors still marked in the margin) ⭐ |
| `Space u d` | Turn diagnostics off / on completely |
| `Space u n` | Dismiss pop-up notifications |

- **Level at startup:** set `DEFAULT_LEVEL` in `lua/plugins/diagnostics.lua` (1 = all, 2 = warnings and errors, 3 = errors only, 4 = hidden).
- **Fewer clang-tidy warnings:** the project's `.clang-tidy` file picks which checks run (e.g. add `-readability-*` to `Checks:`). To switch clang-tidy off, remove `--clang-tidy` from `lua/plugins/lang-cpp.lua`.

### Lists

| Key | Does |
|---|---|
| `Space x x` | All problems in the project |
| `Space x X` | Problems in this file |
| `Space x t` | TODO list |
| `Space x q` | Quickfix list |

---

## Git

lazygit 0.67 is installed (`~/.local/bin/lazygit`, settings in `~/.config/lazygit/config.yml`).

| Key | Does |
|---|---|
| `Space g g` | lazygit |
| `Space g s` | Changed files |
| `Space g l` | Git log |
| `Space g f` | History of this file |
| `Space g b` | Blame this line |
| `Space g B` | Open this file on the remote in a browser |
| `Space g h p` | Preview the change under the cursor |
| `Space g h s` / `Space g h r` | Stage / undo the change under the cursor |
| `Space g h S` / `Space g h R` | Stage / undo the whole file |
| `Space g h d` | Diff this file |
| `[ h` / `] h` | Previous / next change |

**Inside lazygit:** `?` help · `Space` stage · `c` commit · `P` push · `p` pull · `e` edit the file in this Neovim · `q` quit.
lazygit also has a branch graph (*Commits* panel) and branch switching (*Branches* panel, `Space` to check out).

**Diffs in lazygit** are side by side, with line numbers (via delta), in the colours of your current Neovim theme. Outside Neovim, they follow the tmux theme's light or dark setting. Press `|` to switch to a one-column view and back.

**Side-by-side diff in the editor, from lazygit:** select a file, commit, file inside a commit, or branch, and press **`X`**. lazygit hides (it keeps running), and the diff opens in the editor with that file selected (for a file, only that file is listed) with BEFORE / AFTER on the left and right. Press `q` to close the diff, and lazygit comes back exactly where you were. For a branch, it shows what that branch changed since it split from yours. This only works for lazygit opened with `Space g g`, not the `Ctrl+B g` tmux pop-up.

### Source Control sidebar

Like VS Code's Source Control view: your changed files in the left sidebar, under **Staged Changes** and **Changes** (and **Merge Changes** during a merge). The coloured letter on the right says what happened: `M` modified, `A` added, `U` new (not in git yet), `D` deleted, `R` renamed, `!` conflict. The tab bar on top switches the sidebar between **Explorer** and **Source Control**; the number next to *Source Control* is how many files changed. (The explorer's search box is at the bottom of the sidebar, so the tab bar stays on the top line in both.)

| Key | Does |
|---|---|
| `Ctrl+Shift+G`, `Space g e`, or click **Source Control** | Show it (`Space g e` again hides it) ⭐ |
| `Ctrl+Shift+E`, or click **Explorer** | Back to the file tree ⭐ |
| Double-click a file, or `Enter` | Its changes side by side in the editor, next to the sidebar (BEFORE left, AFTER right); the tab reads `Diff <name>`. For a change that isn't staged, the right side is your real file, so you can keep editing. `q` closes the diff ⭐ |
| Click a group title (`STAGED CHANGES`, `CHANGES`) | Fold / unfold it |
| `o` | Open the file |
| `s` or `+` / `u` or `-` | Stage / unstage the file (on a group title: all of the group) ⭐ |
| `d` | Discard the file's changes (asks first; a new file is deleted) |
| `c` | Commit the staged changes: asks for the message. With nothing staged, offers to stage everything first ⭐ |
| `R` | Refresh (normally automatic) |
| Right-click, or `m` | Menu (below) ⭐ |
| `?` | Show these keys |
| `q` | Close |

**Right-click menu:** on a file: *Open Changes*, *Open File*, *Stage* / *Unstage Changes*, *Discard Changes* (*Delete File* for a new file), *Copy Path*, *Copy Relative Path*, *Reveal in Explorer*, *File History*, *Add to .gitignore*. On a group title: *Stage All* / *Unstage All* / *Discard All Changes*. Everywhere: *Commit…*, *Pull*, *Push* (a branch that was never pushed goes to `origin` and is tracked from then on), *Refresh*, *Open lazygit*.

It updates by itself when you save, when anything changes the repo (lazygit, a terminal, a commit), and when you come back to Neovim. git runs in the background, so a big repo doesn't freeze the editor. A new tab page (`Space Tab Tab`) keeps it, like the explorer.

### Squash commits into one

Turn several commits that aren't pushed yet into a single commit. Your files don't change.

**Quickest, in a terminal** in the project:

```bash
git log --oneline origin/main..HEAD   # the commits that will be combined
git reset --soft origin/main          # removes them, keeps all their changes staged
git commit -m "One message for all of it"
```

Use your branch's remote name in place of `origin/main` if it's different (the status bar shows the branch).

**In lazygit** (`Space g g`):

1. `4` to go to the **Commits** panel. The cursor is on the newest commit.
2. `v` to start selecting, then `j` down to the **second-oldest** of the commits to combine. Leave the oldest one out: the selected commits are squashed *into the commit below them*.
3. `s` (squash) and confirm.
4. On the combined commit, `r` to rewrite the message, then `Enter`.

Only squash commits that aren't pushed yet. Squashing pushed commits needs a force-push (`git push --force-with-lease`), which rewrites history other people may already have.

### Commit hooks need an environment (venv, SDK …)

If committing fails because a hook can't find a tool (e.g. *pre-commit* from a Python venv), put the `source …` lines in **`.sdsingh/env.sh`** or **`.envrc`** in the project's root folder (`Space P` → *Environment file* creates it) ⭐. Neovim loads it when it starts in that project (or when you `:cd` into it), and everything you start from Neovim inherits it: lazygit (`Space g g`), terminals, tasks. Leaving the project undoes it.

| Key | Does |
|---|---|
| `.sdsingh/env.sh` or `.envrc` in the project root | `source …` lines Neovim runs for that project (create / edit: `Space P` → *Environment file*). Example: `source "$HOME/venvs/my-project/bin/activate"`. Keep it out of git with `Space P` → *Keep .sdsingh out of git*, or add `/.envrc` to `.git/info/exclude` ⭐ |
| `:ProjectEnv` | Show what the project's `.envrc` loaded ⭐ |
| `:ProjectEnv reload` | Load it again after editing `.envrc` ⭐ |
| `source .envrc` | Outside Neovim (plain shell, `Ctrl+B g` lazygit pop-up), do this yourself first |

### Git history and branches

| Key | Does |
|---|---|
| `Space g t` | **Branch tree**: every local and remote branch's commits as a graph, in its own tab ⭐ |
| `Space g c` | **Compare** two things: pick *from*, then *with*. Choices: `HEAD`, *Working tree* (uncommitted), every local / remote branch and tag ⭐ |
| `Space g v` | All your uncommitted changes, file by file (press again to close) ⭐ |
| `Space g H` | History of this file (in visual mode: history of the selected lines) ⭐ |
| `Space g w` or click the branch name in the status bar | **Switch branch** (includes remote branches): pick one and press Enter. If that branch is checked out in another **worktree**, it offers to open that worktree instead (see below) ⭐ |
| `Space g W` | **Switch worktree**: every worktree of this repo (● = the one you're in), Enter to open one ⭐ |
| `Space g l` | Plain git log list |

### Branch tree right-click menu

In the branch tree (`Space g t`), **right-click a commit** (or press `m` on it) for a menu like VS Code's Git Graph. `R` refreshes the tree, `q` closes it.

| Menu item | Does |
|---|---|
| Copy Branch Name | Copies the branch at that commit (asks which one if there are several) |
| Copy Commit Hash / Copy Commit Message | Copies the full hash / the full message |
| Open Changes | That commit's changes, side by side (same as `Enter`) |
| Select for Compare, then Compare with Selected | Right-click one commit → *Select for Compare*, right-click another → *Compare with Selected*: the diff between them, older on the left ⭐ |
| Compare with Working Changes | That commit vs your files now, including uncommitted changes |
| Reset Current Branch Here → Soft / Mixed / Hard | Moves your current branch to this commit. **Soft** keeps the undone commits' changes staged, **Mixed** keeps them as unstaged edits, **Hard** throws them away *and* your uncommitted changes. Asks first |
| Interactive Rebase from Here | `git rebase -i` starting at this commit (included), in a terminal. Edit the list, then `:wq`. Uncommitted changes are stashed and restored for you |
| Edit Commit Message | Opens the message in an editor; `:wq` saves it. Works for older commits too (newer ones are replayed on top) |

The rewriting items (rebase, edit message) warn you if the commit is already pushed, because you'd have to force-push. The terminal closes by itself when git succeeds; if git fails it stays open (fix it there, or `git rebase --abort`).

### Worktrees

A branch that's checked out in another worktree (e.g. `my-project.worktrees/fix-login`) can't be checked out a second time; git says *"already used by worktree"*. Like VS Code, choosing it with `Space g w` (or any worktree in `Space g W`) asks how to open that worktree instead ⭐:

| Choice | Does |
|---|---|
| Switch this Neovim to … | Like VS Code's *Open in Current Window*: Neovim moves to that folder, the file you were on opens at the same place in the other worktree, and the old worktree's files are closed. Unsaved files: you're asked to save them first (or keep them open) |
| Open in a new tmux window | Like *Open in New Window*: a new tmux window with Neovim in that worktree; this one stays as it is |
| Copy its folder path | For a terminal or another tool |

Worktrees without their own `.envrc` use the main checkout's, so commit hooks work there too.

### Diff view right-click menu

In the diff view's file list (`Space g v`, `Space g c`, `X` from lazygit, …), **right-click a file** (or press `m` on it) for a menu like VS Code's Source Control view. **Rest the mouse** on a file for a tooltip with its full name, path and status (*modified · not staged*, *added · staged*, …).

| Menu item | Does |
|---|---|
| Stage File / Unstage File | Stages the file (or unstages it, in *Staged changes*). On a folder row: the whole folder ⭐ |
| Stage All Changes / Unstage All | Every file at once |
| Discard Changes in File | Throws away your uncommitted changes in that file. Asks first; cannot be undone |
| Add to .gitignore | Choose: ignore this file / folder, all files with its extension, or *only on this machine* (`.git/info/exclude`, not shared). If git already tracks it, offers to stop tracking it (`git rm --cached`; the file stays on disk) ⭐ |
| Open File | Opens the file for editing |
| File History | That file's commits |
| Copy Relative Path / Copy Path | The real file path |
| Refresh | Re-reads git status |
| *(rest the mouse on a file)* | Tooltip with the full file name, path and status ⭐ |

Staging items only appear in the uncommitted-changes view (`Space g v`); when comparing commits there is nothing to stage. Diff view's own keys still work: `-` stage / unstage, `S` stage all, `U` unstage all, `X` discard (`X` does **not** ask first).

### Comparing two commits or branches

| Where | How | Shows |
|---|---|---|
| Neovim | `Space g c`, pick *from*, then *with* | Any two branches, tags, `HEAD` or uncommitted changes, side by side ⭐ |
| Neovim | `Space g t` (branch tree), `V` on one commit, `j` / `k` to the other, `Enter` | All changes in that run of commits |
| Neovim | `Space g t`, right-click a commit → *Select for Compare*, right-click another → *Compare with Selected* | The diff between the two ⭐ |
| lazygit, commits list | `v` on one commit, move to the other, **`X`** | The diff **between** the two commits (older on the left, newer on the right) in the editor; `q` brings lazygit back ⭐ |
| lazygit, any list | **`W`** on a commit or branch, then move to another commit or branch | lazygit's own compare mode: the diff between the two, inside lazygit. `W` again for options (reverse, stop); `Esc` leaves it |

**In the branch tree:**

1. Move with `j` / `k`. Each line shows hash, date, author, branch and tag.
2. `Enter` on a commit: see what that commit changed.
3. To **compare two commits**: put the cursor on one, press `V`, move to the other, press `Enter`.
4. **Right-click a commit** (or `m`): copy, compare, reset, rebase, edit message. See [Branch tree right-click menu](#branch-tree-right-click-menu) ⭐
5. `R` refreshes the tree, `q` closes it.

**Which side is which:** each side of a diff has a label bar on top ⭐:
`◀ BEFORE` (left, red) and `AFTER ▶` (right, green), followed by what that side is: *Working tree* (your files on disk), *Staged*, or a commit with every name pointing at it (`HEAD`, `local branch …`, `remote origin/…`, `tag …`), then hash, message, author and age.
During a merge conflict the bars show diffview's own OURS / LOCAL / THEIRS / BASE instead.

**In a diff (compare / changes / history):** `Tab` / `Shift+Tab` next / previous file · `] c` / `[ c` next / previous change · `g f` open the file · `g ?` all keys · `q` close.
In the changes view the file list lets you stage with `-` (unstage again with `-`).

**Also from the mouse:** right-click in a file → *File History*; right-click a tab → *File history*.

**In the branch switcher:** type to filter · `Enter` switch · `Ctrl+A` create a branch · `Ctrl+X` delete a branch.

---

## Tasks

The task runner (overseer) is VS Code's *Run Task*.

| Key | Does |
|---|---|
| `Ctrl+Shift+B`, `Space o o` | Pick a task and run it; the task panel opens ⭐ |
| `Space o w` | Show / hide the task panel (list on the left, output on the right). The list keeps its width when you open or close the file explorer or Source Control; drag its border to change it |
| `q` in the panel, `Space o c` | **Close the panel** (the task keeps running) ⭐ |
| Double-click, `Ctrl+click`, `gf` or `Enter` on an error in the output | **Open that file at the line** (`file.cpp:42:7: error …`) in the editor, also for long paths the panel wrapped and paths relative to a sub-folder ⭐ |
| Right-click a task (list or output), or `m` on it | **Task menu**: Stop Task / Restart Task (or Run Again when finished), Copy Task Name, Copy Command, Show Output, Remove from List ⭐ |
| `Space o r` | Rerun the last task ⭐ |
| `Space o t` | Actions for a task |
| `Space o z` | How many Zed keys were loaded ⭐ |

**One line per task:** running a task again (e.g. `Alt+R` keys, `Space o r`) reuses its line in the list instead of adding a new one. If the old run is still going (e.g. QEMU), it's stopped first, so it works as a restart.

**Progress:** the task list shows each task's **name** with a status icon ⭐: a green **tick** when it succeeded, a red **cross** when it failed, a blue **arrow** while it runs, a clock while it waits to start, and a yellow "no entry" sign when it was stopped. The status line (bottom right) counts running / finished / failed tasks, and a notification pops up when a task ends.

**Quitting Neovim stops every task you started from it** ⭐ (e.g. QEMU), with `:qa`, `Space q q` or a crash. Shut the VM down first (`Alt+r q x`, or `poweroff` in the QEMU shell) if you want a clean guest shutdown. To keep something running after Neovim closes, start it from a normal terminal instead.

**Full task name** ⭐: long names are cut off in the list. Rest the mouse on a task for a tooltip with its full name, status, command and folder; it disappears when the mouse moves away. With the keyboard, press `K` on the task (moving closes it).

**Scrollbar** ⭐: when the list is longer than the panel, a scrollbar appears on its right edge. Drag it with the mouse to move quickly, or click above / below it to jump a page. Every other window has the same VS Code-style scrollbar, which also marks diagnostics, search hits, merge conflicts and marks (`:ScrollViewToggle` hides it for now).

**Inside the task panel:** right-click or `m` task menu · `K` full task name · `{` / `}` previous / next task · `Enter` actions (**stop**, restart, …) · `o` open output · `Ctrl+F` output in a floating window · `dd` remove a finished task · `?` help.
**Interactive tasks** (e.g. QEMU shell): select it → `o` → press `i` to type into it.

### Where tasks come from

| File | Shown as | Notes |
|---|---|---|
| `.sdsingh/tasks.json` | `<label>` | **Your own tasks with shortcut keys** (format below). Once it exists, it replaces `.zed/tasks.json` and the Zed task keys. ⭐ |
| `.zed/tasks.json` | `zed: <label>` | All values filled in. Import them into `.sdsingh/tasks.json` with `Space P` → *Import tasks*. ⭐ |
| `.vscode/tasks.json` | `<label>` | `${command:cmake.*}` only works inside VS Code, so those tasks fail here. After an import they're listed twice (same name): pick either. |
| Makefile, CMake presets, npm… | as named | Detected automatically. |

### Project tasks file: `.sdsingh/tasks.json`

Tasks plus their shortcut keys, in one file in the project ⭐. Create it with `Space P` → *Tasks file* (a commented example), or *Import tasks* (copies `.zed/tasks.json` + `.vscode/tasks.json`, with keys from `.zed/keymap.json`). Changes load at once: saving it in Neovim, or any other editor or tool changing the file (a note says *Reloaded … (changed on disk)*). A Zed `tasks.json` array or a VS Code `tasks.json` can be pasted in as-is.

```jsonc
{
  "tasks": [
    { "label": "Build", "command": "cmake --build build -j", "keys": "alt-r b" },
    {
      "label": "Test",
      "command": "ctest",
      "args": ["--output-on-failure"],     // optional, added after the command
      "cwd": "${workspaceFolder}/build",   // optional, default: the project folder
      "env": { "CTEST_PARALLEL_LEVEL": "8" },
      "keys": "<leader>pt"                 // Zed style ("alt-r t") or Neovim style
    }
  ]
}
```

| Field | Does |
|---|---|
| `label` | Name in the task list (required) |
| `command` | Shell command (required); `args` are added after it |
| `cwd` | Folder to run in; default the project folder |
| `env` | Extra environment variables |
| `keys` | Shortcut in normal mode: Zed style `alt-r b`, `ctrl-shift-b` or Neovim style `<M-r>b`, `<leader>pb` |
| `${workspaceFolder}`, `$ZED_WORKTREE_ROOT` | The project folder |
| `${file}`, `${fileBasename}`, `${fileDirname}`, `${relativeFile}` | The current file |
| `${userHome}`, `${env:NAME}` | Home folder, an environment variable |
| `${input:id}` | **Asked for each time the task runs**, like VS Code: a list to pick from or a text box, defined in `"inputs"` (below) ⭐ |

Keep `.sdsingh/` out of git (`Space P` → *Keep .sdsingh out of git*), or commit it so your team shares the tasks.

**Inputs** ⭐ (VS Code's `inputs`, same format): values a task asks for when it starts, from its key, `Ctrl+Shift+B`, or *Restart* / *Run Again*. One popup per input, in the order they appear in the command. The default comes first; later, the value you used last. `Esc` cancels the run. Importing from VS Code (`Space P`) brings its inputs along.

```jsonc
{
  "tasks": [
    { "label": "Unit tests", "command": "ctest --preset ${input:preset} -R '${input:filter}'", "keys": "alt-r t" }
  ],
  "inputs": [
    { "id": "preset", "type": "pickString", "description": "Preset", "options": ["debug", "release"], "default": "debug" },
    { "id": "filter", "type": "promptString", "description": "Test filter", "default": ".*" }
  ]
}
```

`pickString` options can also be `{ "label": "Release build", "value": "release" }`; a `promptString` with `"password": true` hides what you type. Inputs are filled in before the command runs, so no `read -p` prompts in the task terminal are needed.

**Live status displays** ⭐: the task output is a real terminal, so a script that redraws its screen in place (move to the top with `\033[H`, clear the rest with `\033[J`, like `watch`) shows as a live dashboard in the task panel, e.g. the state of devices or services refreshed every second. Keep such a script next to the tasks file (`.sdsingh/`) and stop it from the task menu (right-click → *Stop Task*).

### Zed keymaps

When a project has `.zed/keymap.json` or `.zed/keymap.example.json`, its task keys work in Neovim too ⭐. Press `Alt+r` and wait to see them. Once the project has `.sdsingh/tasks.json`, the task keys come from its `"keys"` fields instead: edit a key there and save, and the new key works at once (the old one stops).

Example: `"keys": "alt-r b"` on a task, and `"groups": { "alt-r": "tasks", "alt-r q": "QEMU" }` to name the prefixes in the key menu ([format](#project-tasks-file-sdsinghtasksjson)).

To support more Zed actions, add them to the `actions` table in `lua/config/zed.lua`.

---

## C and C++

| Key | Does |
|---|---|
| `Space c h` | Switch header ⇄ source |
| `g d` / `g r` | Definition / references |
| `Space c a` | Quick fixes (clang-tidy, missing includes) |
| `Space c f` | Format with the project's `.clang-format` |
| `:LspRestart` | Restart clangd (after rebuilding) |

For any C++ project, clangd needs:

1. A build database, `compile_commands.json` (CMake: `-DCMAKE_EXPORT_COMPILE_COMMANDS=ON`). It's found in the project root, in `build/`, or in `build/<preset>/` (the newest one). A git worktree that hasn't been built yet borrows the main checkout's database ⭐, with the source paths moved to the worktree, so go to definition opens the worktree's files and not the main checkout's.
2. One configure run, so generated headers (Qt `*_autogen`) exist.
3. Permission to ask the cross-compiler for its standard headers. This is set in `lua/plugins/lang-cpp.lua` (`--query-driver` for `~/.sdk*`). Without it you get "unknown type name" and "no template named 'vector'".

**Many errors in one header** (`'boost/…' file not found`, then `std::` errors like *no type named '_Tp_alloc_type'*, *unknown type name* in a macro like `BOOST_HANA_ADAPT_STRUCT`, *Too many errors emitted*): clangd found no build database, so it guessed a generic command without the SDK. The first error causes the rest. Build once (or check the database is where point 1 says), then `:LspRestart`. To see what clangd used: `:LspLog`, or in a shell `clangd --check=path/to/file.h`. Look for "Generic fallback command" (bad) vs "Compile command inferred from …" (good).

---

## AI

```text
┌────────────┬──────────────────────────────┬────────────────────────────┐
│ Explorer   │  Editor                      │  AI panel (right)          │
│ Ctrl+E     │  Copilot suggestions (Tab)   │  Space a …  chats + CLIs   │
│ Outline    │                              │  Space C …  Claude Code    │
│ Space c s  │                              │                            │
├────────────┴──────────────────────────────┴────────────────────────────┤
│  Tasks Space o w  ·  Terminal Ctrl+/  ·  lazygit Space g g             │
└────────────────────────────────────────────────────────────────────────┘
```

**Which one to use?**

- **Chat sidebar (`Space a 1`–`4`, `Space a o`):** ask questions and let Copilot, Claude Code or Codex edit, approving each change in the chat. Start here.
- **Claude Code panel (`Space C`):** the full Claude Code CLI; its edits open as side-by-side diffs.
- **CLI agents panel (`Space a a`, `Space a x`, `Space a g`):** the plain Codex / Copilot CLI in a split.

`Space a` shows all of them in one popup, in sections: *Chat sidebar*, *CLI agents panel*, *Copilot*.

### Copilot completions

Copilot is **off when Neovim starts**: its server takes ~300 MB in every Neovim. Switch it on when you want suggestions; switching it off stops it again. To have it on from the start, set `"copilot": { "autostart": true }` in `~/.config/sdsingh/settings.json`.

| Key | Does |
|---|---|
| `Space a c` | Copilot on / off (grey suggestions and next edits) |
| `Tab` | Accept the grey suggestion, or jump to / apply a suggested next edit |
| `Alt+]` / `Alt+[` | Next / previous suggestion |
| `Space u N` | Turn next-edit suggestions on / off |
| `:LspCopilotSignIn` | Sign in (for GitHub Enterprise, set the host first: `Space P` → *Copilot host*) |

### Chat walkthrough

1. **Save your files** (`Ctrl+S`). The agent reads files from disk.
2. **Open a chat:** `Space a 1` = Copilot, `Space a 2` = Claude Code, `Space a 3` = Codex, `Space a 4` = OpenCode with your own / local models. The first start takes a few seconds.
3. **Add context (optional):** select code and press `Space a A`, or type `#{buffer}` (this file) or `#{diagnostics}` in your message.
4. **Ask:** type in the chat, then `Ctrl+S` to send (or `Esc`, then `Enter`). `q` stops the answer.
5. **Ask for a change**, e.g. "add null checks to the constructor in #{buffer}".
6. **Approve or reject.** Before writing a file, the agent asks in the chat:

   | Key | Means |
   |---|---|
   | `g v` | View the change as a diff (`}` / `{` jump between changes) |
   | `g 2` | **Accept** this change |
   | `g 3` | **Reject** this change |
   | `g 1` | Always accept **this kind** of change (the agent decides what counts: often just this command or tool, so other ones still ask) |
   | `g 4` | Cancel |

   Accepted changes are written to the file. To undo one: `u` in that file, or `Space g h r` on the change.
   To stop being asked: `g t y` in the chat → **Auto** (reads, edits and safe commands allowed, the rest still asked) or **YOLO** (everything allowed), for that chat. For **every new chat**: `Space P` → *Chat approvals* ⭐ (also switches chats already open).
7. **Hide or close:** `Space a o` hides the chat and keeps the conversation (same key reopens it). `Ctrl+C` in the chat closes it, but the agent keeps the conversation, so you can get it back later.
8. **Get an old chat back** (also after quitting Neovim): `Space a h`, pick the agent, then pick the chat. See [Getting old chats back](#getting-old-chats-back).

**Before first use:**

- Copilot: sign in once (`Space P` shows the state and signs in).
- Claude Code: `Space P` → *Claude Code* runs `claude setup-token` and saves the token to `~/.zshrc.local`; restart the terminal.
- Codex: run `codex login`.

### Getting old chats back

Quitting Neovim closes the panels, but the conversations are not lost. Each agent saves them **per project folder**, so open Neovim in the same project first.

| You used | Get it back with | Then |
|---|---|---|
| Chat sidebar (`Space a 1/2/3`) | `Space a h` | pick Copilot / Claude Code / Codex, then pick the chat (newest first, e.g. "(3h) build is failing"). The whole conversation is shown again and you can keep going. |
| Chat sidebar, already open | type `/resume` and send it | same list. Only works in a chat where you haven't sent anything yet. |
| Claude Code panel (`Space C c`) | `Space C r` (choose) / `Space C C` (most recent) | |
| CLI panel (`Space a x/g/k`) | `Space a r` | pick claude / copilot / codex; the tool shows its own list of past sessions. |

If the list says *No previous sessions found*, Neovim was started in a different folder (`:pwd` shows which).

### Chat sidebar keys

| Key | Does |
|---|---|
| `Space a o` | Show / hide the chat (hiding keeps the session running) |
| `Space a 1` / `Space a 2` / `Space a 3` / `Space a 4` | New chat: Copilot / Claude Code / Codex / OpenCode (local models) |
| `Space a h` | Resume an earlier chat (pick agent, then chat) |
| `Space a A` (visual) | Add selection to the chat |
| `Space a m` | Ready-made actions (explain, fix, tests…) |
| `Space a q` | **AI usage**, like VS Code's Copilot menu: premium requests used / left, chat and completions, plan, reset date, and a warning when premium requests run out. `r` refreshes. On plans with token-based billing *every* Copilot chat model counts as premium, `auto` included: when they're used up, Copilot chat stops until the reset, so use Claude Code (`Space a 2`) or Codex (`Space a 3`) meanwhile; completions keep working ⭐ |
| `Ctrl+S`, or `Enter` in normal mode | Send |
| `q` | Stop the answer (the chat stays open, so you can type again) |
| `Ctrl+C` | Close the chat **and end its Claude / Copilot / Codex session** (also from insert mode). Get it back later with `Space a h` |
| `g a` | Switch backend / model. To change only the model and keep the chat going, pick the same agent (e.g. *copilot_acp*), then the model ⭐ |
| `g x` | Clear the chat |
| `g r` | Regenerate the last answer |
| `g t y` | Approval mode (Ask / Auto / YOLO) |
| `?` | All chat keys |
| `#{buffer}`, `#{diagnostics}`, `/file` | Add context in a message |
| `\compact`, `\usage` etc. | The agent's own slash commands, typed with a **backslash** (sent as `/compact`, `/usage`); typing `\` lists them. `\usage` in a Claude chat shows your Claude plan usage ⭐ |

Copilot in the chat runs through the Copilot CLI, because CodeCompanion's built-in Copilot connection only works with github.com.

A chat that stays hidden (`Ctrl+;` / `Space a o`) and idle for 15 minutes stops its agent (Copilot CLI, Claude, Codex: 200-450 MB each). The chat stays as it is: your next message starts the agent again in the same session, so it remembers the conversation. Change the time with `vim.g.chat_agent_idle_minutes`.

### Local models in the chat (OpenCode)

`Space a 4` opens a chat with [OpenCode](https://opencode.ai), an agent like Claude Code that works with **any** model: local ones from Ollama or Magnitude, or any OpenAI-compatible server. It edits files, runs commands and asks for approval exactly like the other chats; `g a` → *opencode* → the model switches models, and `Space a h` resumes its chats. Make it the default with `Space P` → Default chat.

The models come from `~/.config/opencode/opencode.json` (yours, not part of this repo). In WSL, servers running on Windows are at `{env:WINDOWS_HOST}`, which the shell and Neovim fill in with Windows' address (it can change after a reboot):

```json
{
  "provider": {
    "ollama": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "Ollama",
      "options": { "baseURL": "http://{env:WINDOWS_HOST}:11434/v1" },
      "models": { "qwen3-coder:30b": { "name": "Qwen3 Coder 30B", "tools": true, "limit": { "context": 32768, "output": 8192 } } }
    },
    "magnitude": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "Magnitude",
      "options": { "baseURL": "http://{env:WINDOWS_HOST}:10100/inference/v1", "apiKey": "{env:MAGNITUDE_API_KEY}" },
      "models": { "<model id>": { "name": "…", "tools": true } }
    }
  },
  "model": "ollama/qwen3-coder:30b"
}
```

- **Model ids** must be the server's own: `ollama list`, or for Magnitude `magnitude models list` (the long `hf:…` id). Check with `opencode models`.
- **Ollama on Windows** must accept connections from WSL: set the Windows user variable `OLLAMA_HOST=0.0.0.0`, and restart Ollama. Agents need a long context: also set `OLLAMA_CONTEXT_LENGTH=32768` (Ollama's default is too short for the agent's instructions, so tools fail).
- **Magnitude** wants its key from WSL (Settings → Network access); put it in `~/.zshrc.local` as `MAGNITUDE_API_KEY` (or straight into `opencode.json`; keep that file readable only by you: `chmod 600`).
- **Pick a model that fits:** an agent's opening instructions are ~15–20 K tokens. A model that just fits in the GPU has no room left for that (Magnitude: *"the request's context needs … bytes of memory"*). Use a smaller model, a shorter context, or let it use system RAM. Models need tool support (`"tools": true`).

### Claude Code panel

| Key | Does |
|---|---|
| `Space C c` | Open / close Claude Code |
| `Space C f` | Focus Claude Code |
| `Space C s` | Send selection (visual) / add file (in the explorer) |
| `Space C b` | Add the current file |
| `Space C a` / `Space C d` | **Accept / reject** the proposed diff |
| `Space C r` / `Space C C` | Resume an old session / continue the last one |
| `Space C m` | Choose model |

To check the connection, type `/ide` in Claude; it should list Neovim.

### CLI agents panel

| Key | Does |
|---|---|
| `Space a x` | Codex |
| `Space a g` | Copilot CLI |
| `Space a k` | Claude (plain CLI) |
| `Space a r` | Resume an earlier CLI session (claude / copilot / codex) |
| `Space a a` / `Space a s` | Show / hide panel, pick a tool |
| `Space a t` / `Space a v` / `Space a f` | Send cursor position / selection / file |
| `Space a p` | Prompt templates (explain, fix, review, tests…) |
| `Space a d` | End a session |

### Adding another AI tool

- **LazyVim extra:** `:LazyExtras` → an `ai.*` entry → `x`. Watch for key clashes on `Space a`.
- **Another CLI in the agents panel:** add it to `tools` in `lua/plugins/ai-sidekick.lua`.
- **Another chat backend:** add an ACP adapter (e.g. `gemini_cli`, `goose`) in `lua/plugins/ai-codecompanion.lua`.

---

## Markdown

Markdown files render in place (headings, tables, code blocks, checkboxes) ⭐.
The line under the cursor and insert mode show the raw text.

| Key | Does |
|---|---|
| `Space u m` | Turn rendering on / off |
| `Space c p` | Live preview in the Windows browser (updates as you type), **with mermaid diagrams** (```` ```mermaid ```` blocks: flowchart, sequence, class, state, ER, gantt, pie, mindmap, timeline, git graph …) ⭐ |
| `g d` on a link | Follow the link (also to `#headings`) |
| `Space s s` | Jump to a heading |
| `Space c f` | Format |

- **Mermaid in the editor:** the code gets syntax colours; the diagram itself only shows in the browser preview (a terminal can't draw images).
- **Preview does nothing?** Its server runs with node (the plugin's prebuilt one crashes). Rebuild it with `:Lazy build markdown-preview.nvim`.
- **Lint rules:** `~/.config/markdownlint/.markdownlint-cli2.yaml` (line length, inline HTML and table style are switched off).
- **Table of contents:** put `<!-- toc -->` in a file and press `Space c f` to fill it in.

---

## Themes

Press `Space u C` ⭐: the list starts on your current theme (marked ●, also shown in the title).
Move with `Ctrl+J` / `Ctrl+K` or the arrow keys to preview each theme live, type to filter, `Enter` to keep, `Esc` to go back.
**Your choice is remembered** after a restart.

| Style | Dark | Light |
|---|---|---|
| VS Code | `vscode` (Dark+) | `github_light_default` |
| Material | `material-darker`, `material-oceanic`, `material-palenight`, `material-deep-ocean` | `material-lighter` |
| Monokai | `monokai-pro`, `-spectrum`, `-machine`, `-octagon`, `-ristretto`, `-classic` | `monokai-pro-light` |
| One Dark (Atom) | `onedark` | — |
| GitHub | `github_dark_default`, `github_dark_dimmed` | `github_light`, `github_light_default` |
| Tokyo Night | `tokyonight-night`, `-storm`, `-moon` | `tokyonight-day` |
| Catppuccin | `catppuccin-mocha`, `-macchiato`, `-frappe` | `catppuccin-latte` |
| Kanagawa | `kanagawa-wave`, `kanagawa-dragon` | `kanagawa-lotus` |
| Rosé Pine | `rose-pine`, `rose-pine-moon` | `rose-pine-dawn` |
| Nightfox | `carbonfox`, `nightfox`, `nordfox`, `terafox` | `dayfox`, `dawnfox` |

- **Add a theme:** add `theme("author/repo")` in `lua/plugins/colorscheme.lua` and restart; it appears in the list.
- **Remembered name:** the exact variant you picked (e.g. `monokai-pro-light`) is saved and marked ●, even though some themes report a shorter internal name.
- **Default before anything was picked:** `FALLBACK` in the same file (`tokyonight`).
- **`vscode` in light mode:** run `:set background=light` after picking it.
- **monokai-pro (all variants):** the explorer's folder names, paths and tree lines are re-coloured from the theme's own palette, because the original colours are faint and draw mismatched grey blocks. See `fix_monokai_explorer` in `lua/plugins/colorscheme.lua`.
- **Tab bar icons** take the background of their tab in every theme (fixed in `lua/plugins/ui-tweaks.lua`).
- **Menus** ⭐ (right-click menu, completion list) have a rounded border and a background a bit further from the editor's than the panels.
- **Panels are tinted** ⭐: the task panel, terminals (including the Claude Code / agent panels), the AI chat and the problem lists get a background slightly lighter (dark themes) or darker (light themes) than the editor, so you can tell them apart. Adjust `PANEL.amount` (0.03 subtle … 0.12 strong) or the window list in `lua/plugins/ui-tweaks.lua`.

---

## UI toggles

All under `Space u`:

| Key | Toggles |
|---|---|
| `Space u v` | Diagnostic level ⭐ |
| `Space u d` | Diagnostics on / off |
| `Space u m` | Markdown rendering |
| `Space u N` | Copilot next-edit suggestions |
| `Space u w`, `Alt+Z` | Line wrap at the window edge. In the diff view both sides wrap together (lines stay aligned) and it stays on when you switch files ⭐ |
| `Space u l` / `Space u L` | Line numbers / relative numbers |
| `Space u h` | Inlay hints |
| `Space u s` | Spell check |
| `Space u f` | Format on save |
| `Space u z` / `Space u Z` | Zen mode / zoom |
| `Space u b` | Dark / light background |
| `Space u C` | Theme picker ([Themes](#themes)) ⭐ |
| `Space u n` | Dismiss notifications |
| `:ScrollViewToggle` | Scrollbars on / off (until restart). Scrollbars appear in every window that has more lines than fit, the diff view included; they use the theme's menu-scrollbar colour so they're visible on light themes and diff colours ⭐ |

---

## Terminal and sessions

| Key | Does |
|---|---|
| `Ctrl+/` | Show / hide the terminal |
| `Space f t` | Terminal in the project root |
| `Space q s` | Restore the session for this folder |
| `Space q l` | Restore the last session |
| `Space q S` | Pick a session |
| `Space q d` | Don't save the session on exit |
| `Space q q` | Quit everything |

In a terminal: `Esc Esc` returns to normal mode, `i` starts typing again.

### tmux

tmux keeps your terminals, Neovim and long-running tools alive after Windows Terminal closes. Several projects can stay open side by side, and you come back to them with one command. Everything below already works with Neovim inside tmux, including `Ctrl+Shift+F/H/B/P`, colours, the mouse and the clipboard.

**Start:** in a project folder type `t`. It creates a session named after the folder, or goes back to it if it exists. `t name` opens a session by name. Closing Windows Terminal only *detaches*; `t` again brings everything back.

**The prefix is `Ctrl+B`:** press it, let go, then press the key. `Ctrl+B ?` lists every key.

| Key | Does |
|---|---|
| `Ctrl+H` / `Ctrl+J` / `Ctrl+K` / `Ctrl+L` | Move to the pane left / below / above / right. Also moves between **Neovim windows**, and from the edge of Neovim into the next tmux pane. |
| `Ctrl+W h` | (in Neovim) left window or pane; `Ctrl+H` in Neovim stays *Replace in file* |
| `Ctrl+B \|` (or `Ctrl+B \`) / `Ctrl+B -` | Split side by side / top and bottom, in the **same folder** |
| `Ctrl+B x` | Close pane |
| `Ctrl+B z` | Zoom the pane to full size and back (🔍 in the tab name) |
| `Ctrl+B H` `J` `K` `L` | Resize the pane (keep pressing); or drag the border with the mouse |
| `Ctrl+B c` | New window (tab), in the same folder |
| `Ctrl+B 1`…`9` / click its name in the bar | Go to window *n* |
| `Ctrl+B Tab` | Last window |
| `Ctrl+B ,` | Rename window |
| `Ctrl+B g` | **lazygit** in a pop-up for this folder |
| `Ctrl+B t` | Scratch shell in a pop-up (close with `exit`) |
| `Ctrl+B s` or `Ctrl+B f` | **Switcher pop-up:** every session, window and pane, with a live preview. Type to filter by name, program or folder, then `Enter` to go there. `Ctrl+X` closes the selected one, `Ctrl+R` renames it, and a new name + `Enter` creates a session. |
| `Ctrl+B S` / `Ctrl+B w` | tmux's own full-screen tree of sessions / windows |
| `Ctrl+B d` | Detach: leave tmux, everything keeps running |
| `Ctrl+B Ctrl+L` | Clear the shell screen (`Ctrl+L` itself moves to the right pane) |
| `Ctrl+B T` | **Theme picker:** live preview while you move, `Enter` keeps, `Esc` goes back. The last entry turns *Follow Neovim's theme* on or off. |
| `Ctrl+B r` | Reload `~/.tmux.conf` |

**Scrolling and copying:** scroll with the mouse wheel, or `Ctrl+B Enter` to enter scroll mode, then use `v` to start a selection, `Ctrl+V` for a block, and `y` to copy to the Windows clipboard. Selecting with the mouse copies too. `q` leaves scroll mode.

**After a reboot:** sessions are saved every 10 minutes and restored automatically when tmux starts again: windows, panes, folders, and Neovim reopened with its files. Tasks such as QEMU are not restarted. Save now with `Ctrl+B Ctrl+S`, restore with `Ctrl+B Ctrl+R`.

**A closed session:** `t` / `t name` for a session that isn't running brings it back from the newest snapshot that still has it (windows, panes, folders, Neovim), even when tmux kept running with other sessions. That's needed because the automatic restore only happens when tmux starts, and the next save (within 10 min) no longer contains a closed session. Without a snapshot it starts a new, empty session.

**Status bar:** session name on the left (turns red while the prefix is pressed), windows in the middle, CPU, RAM, weather (updated every 15 min) and time on the right. Set the weather city with `Space P` → *Weather (tmux)* in Neovim; without one it's left out.

**Themes:** catppuccin (mocha, macchiato, frappe, latte), tokyonight night/day, rose-pine and rose-pine-dawn, kanagawa wave/lotus, monokai-pro and monokai-pro-light, github dark/light, onedark, nord, gruvbox, material and vscode. The choice is remembered. With *Follow Neovim's theme* on, picking a theme in Neovim (`Space u C`) also switches tmux to the closest match; Neovim themes with no tmux version get catppuccin mocha (dark) or latte (light).

**Plugins:** `Ctrl+B I` installs new ones, `Ctrl+B U` updates. Config: `~/.tmux.conf` (old one: `~/.tmux.conf.bak-20261207`).

---

## Completion menu

| Key | Does |
|---|---|
| `Ctrl+Space` | Open the menu |
| `Ctrl+N` / `Ctrl+P` (or arrows) | Next / previous item |
| `Enter`, `Ctrl+Y` | Accept |
| `Ctrl+E` | Close the menu |
| `Tab` / `Shift+Tab` | Next / previous snippet field (also accepts Copilot) |

---

## Troubleshooting

| Problem | Fix |
|---|---|
| Line numbers still relative | That Neovim was started before the change. Restart it, or run `:set nornu`. |
| `F12` acts like End | The laptop keyboard sends End. Use `Fn+F12` or turn on Fn-Lock (often `Fn+Esc`). To see what arrives, in insert mode press `Ctrl+V` then the key: `<F12>` is correct. `g d` / `g r` always work. |
| `Ctrl+Shift+F/H/B/P` don't work | Restart Windows Terminal once. They rely on four `sendInput` actions in its `settings.json` (backup: `settings.json.bak-20261207`). |
| `Ctrl+;`, `Ctrl+,`, `Ctrl+.` do nothing | The terminal doesn't send them. Use `Space a o`, `Space C f`, `Space a a`. |
| C++ shows "unknown type" / "no template named vector" / "'boost/…' file not found" | See [C and C++](#c-and-c): no build database found. Build once, then `:LspRestart`. |
| Claude Code chat doesn't start | `CLAUDE_CODE_OAUTH_TOKEN` is missing. See [Chat walkthrough](#chat-walkthrough). |
| Chat says **"Failed to create session"** | The ACP bridge is too old for your `~/.claude/settings.json` (e.g. `"defaultMode": "auto"`). Update it: `npm i -g @agentclientprotocol/claude-agent-acp` (the old `@zed-industries/…` package is no longer updated). Details: `:e ~/.local/state/nvim/codecompanion.log`. |
| `clangd: -32602 … only supports 'file' URI scheme` or `Client marksman quit with exit code 1` in the diff view | Fixed ⭐: language servers are not started on the diff view's old / staged side (`diffview://…`), which isn't a real file. The editable side keeps clangd. Restart Neovim if you still see it. |
| Copilot not suggesting | `Space c l` should list `copilot`. Run `:LspCopilotSignIn`. |
| A `.vscode` task fails | It probably uses `${command:cmake.*}`. Run the `zed:` version instead. |
| File-type icons look tiny | The terminal font must be a non-*Mono* Nerd Font. The Ubuntu profile now uses **JetBrainsMono Nerd Font** (was *ZedMono Nerd Font Mono*; backup `settings.json.bak-font-20261207`). Restart Windows Terminal. |
| Icons in the tab bar have the wrong background | Fixed in `lua/plugins/ui-tweaks.lua`: icons are re-coloured from their own tab (selected / visible / background) after every theme change. If it comes back, restart Neovim. |
| Text size / line spacing | Set by Windows Terminal, not Neovim. The Ubuntu profile matches VS Code: JetBrainsMono Nerd Font, 10.5 pt (= VS Code's 14 px), line height 1.6, normal weight, ligatures off (backup `settings.json.bak-typography-20261207`). |
| Something else | `:checkhealth`, `:messages`, `Space n` (notifications). |

---

## Config files

Everything lives in `~/.config/nvim` (backup of the original: `~/nvim-config-backup-20261207.tgz`).

| File | Controls |
|---|---|
| `lazyvim.json` | Enabled extras (AI, C++, CMake, markdown, tasks, outline, …) |
| `lua/config/options.lua` | Absolute line numbers |
| `lua/plugins/notifications.lua` | `Space n` history: wrapped plain text, no markdown or diagnostics |
| `lua/plugins/dashboard.lua` | Start screen title (SDSINGH in place of the LazyVim logo); edit the block letters there to change it |
| `lua/config/keymaps.lua` | VS Code shortcuts, Ctrl+Click |
| `lua/config/help.lua` | `Space h` tabbed help and search (built from this file's tables) |
| `lua/config/zed.lua` | Loads `.zed/tasks.json` and `.zed/keymap*.json`, stops tasks when Neovim quits |
| `lua/plugins/tasks.lua` | Task runner, status icons in the task list, task list width, task progress in the status line, `q` to close, scrollbars (nvim-scrollview) |
| `lua/config/autocmds.lua` | Language servers only on real files (none on `diffview://` buffers) |
| `lua/config/ai_usage.lua` | `Space a q` AI usage popup (asks the Copilot language server) |
| `lua/config/platform.lua` | Linux / macOS / Windows / WSL differences: which shell runs tasks, Windows clipboard and paths, Windows' address from WSL (`WINDOWS_HOST`) |
| `lua/config/tab_panels.lua` | `Space Tab Tab` keeps the explorer / task panel / Source Control in the new tab |
| `lua/config/worktrees.lua` | `Space g w` / `Space g W`: open a branch's worktree instead of failing |
| `lua/config/setup_panel.lua` | `Space P` setup panel |
| `lua/config/settings.lua` | Per-user settings (`~/.config/sdsingh/settings.json`) with defaults |
| `lua/config/project_tasks.lua` | `.sdsingh/tasks.json`: tasks, keys, import from `.zed` / `.vscode` |
| `lua/config/project_env.lua` | Loads the project's `.envrc` (venv / SDK for commit hooks); `:ProjectEnv` |
| `lua/config/task_jump.lua` | Open `file:line` from build output (task panel, terminals) on click / `gf` |
| `lua/config/task_inputs.lua`, `lua/overseer/component/sdsingh_inputs.lua` | `${input:…}` in project tasks: the popups before each run |
| `lua/config/task_menu.lua` | Task panel right-click menu (restart, stop, copy name …) |
| `lua/config/hover.lua` | Mouse-hover tooltips: code details from the language server, full file name in the explorer and diff view, full task name in the task panel |
| `lua/config/task_hover.lua` | The task panel's tooltip (mouse hover or `K`) |
| `lua/config/diffview_menu.lua` | Diff view right-click menu (stage / unstage / discard / copy path …) |
| `lua/plugins/diagnostics.lua` | `Space u v` levels, `DEFAULT_LEVEL` |
| `lua/plugins/lang-cpp.lua` | clangd settings for the SDK; finds `build/<preset>/compile_commands.json` and the worktree fallback |
| `lua/plugins/explorer.lua` | Explorer shows dot files and git-ignored files; Explorer / Source Control tab bar and keys |
| `lua/config/scm.lua` | Source Control sidebar: changed files, stage / unstage / discard / commit, right-click menu |
| `lua/plugins/colorscheme.lua` | Themes, theme picker, remembering your choice, monokai-pro explorer colours |
| `lua/plugins/git.lua` | Branch tree, compare, file history, switch branch, clickable branch in the status bar |
| `lua/config/git_tree_menu.lua` | Right-click menu in the branch tree |
| `lua/plugins/tmux.lua` | Moving between Neovim windows and tmux panes |
| `~/.tmux.conf` | tmux keys, mouse, clipboard, session saving |
| `~/.config/tmux/theme-setup.conf` | tmux theme and status bar (`Ctrl+B T` rewrites `theme.conf` next to it) |
| `setup/` | Moving to a new machine: `export.sh`, `install.sh`, `restore-project-files.sh` (puts your projects' `.zed/` and `.envrc` back after cloning), guide `NEW-MACHINE.md` |
| `lua/plugins/file-menu.lua` | Copy paths, right-click menus, tab right-click / middle-click |
| `lua/plugins/ui-tweaks.lua` | Tab bar icon colours follow the theme; tinted panel backgrounds |
| `lua/plugins/lang-markdown.lua` | Markdown rendering, browser preview, lint rules |
| `lua/plugins/ai-copilot.lua` | Copilot (host from the settings file) |
| `lua/plugins/ai-codecompanion.lua` | Chat sidebar backends (Copilot, Claude Code, Codex, OpenCode) |
| `lua/plugins/ai-claudecode.lua` | Claude Code panel |
| `lua/plugins/ai-sidekick.lua` | CLI agents panel, next-edit suggestions |

Outside Neovim: `~/.zshrc` and `~/.p10k.zsh` (shell, see [Shell](#shell)), `~/.config/lazygit/config.yml`, `~/.config/markdownlint/.markdownlint-cli2.yaml`, and the Windows Terminal `settings.json`. All of them are links into the `sdsingh-devbox` checkout.

---

## Shell

zsh with oh-my-zsh and the powerlevel10k prompt ⭐. The config is `~/.zshrc` (shared); put your own lines and tokens in `~/.zshrc.local`, which is sourced last and never shared.

| Key | Does |
|---|---|
| `t` (or `t .`) / `t name` | tmux session for the current folder / named session: opens it, re-attaches, or brings a closed one back from its snapshot ⭐ |
| `z part-of-name` | Jump to a folder you've visited (zoxide) ⭐ |
| `Ctrl+R` | Search command history (fzf) ⭐ |
| `Ctrl+T` / `Alt+C` | Pick a file to insert / a folder to `cd` into (fzf, with preview; `Ctrl+/` toggles it) ⭐ |
| `ls`, `ll`, `la`, `tree` | Listings with icons and git status (eza) ⭐ |
| `→` or `End` | Accept the grey suggestion from your history (zsh-autosuggestions) ⭐ |
| `vim` | Opens Neovim |
| `p10k configure` | Change the prompt style (saved to `~/.p10k.zsh`) |

## Setup panel

`Space P` (or `:Setup`, or `P` on the start screen) ⭐. One place for everything a new user sets up. Move with `j` / `k`, press `Enter` (or double-click) to change or run an item. `R` reloads the project's tasks and environment, `e` opens the settings file, `q` closes.

| Item | Does |
|---|---|
| Tasks file | Creates `.sdsingh/tasks.json` from a commented example, or opens it ([format](#project-tasks-file-sdsinghtasksjson)) |
| Import tasks | Copies `.zed` / `.vscode` tasks (and Zed task keys) into `.sdsingh/tasks.json`; an existing file is backed up |
| Task file format | Shows the example with every field and variable (`y` copies it) |
| Environment file | The project's environment file (`.sdsingh/env.sh` or `.envrc`): creates or edits it. **Why:** everything started from Neovim (lazygit commits and their git hooks, tasks, terminals) gets these variables, e.g. a Python venv or an SDK. Like direnv; undone when you leave the project. See [Commit hooks need an environment](#commit-hooks-need-an-environment-venv-sdk-) |
| Keep .sdsingh out of git | Adds it to `.git/info/exclude` (this machine only) |
| Copilot host | `github.com` or your GitHub Enterprise host (e.g. `mycompany.ghe.com`); asks to restart |
| Copilot in the editor | Signed in or not; `Enter` runs `:LspCopilotSignIn` |
| Copilot CLI / chat | Opens `copilot` in a terminal to `/login` once |
| Claude Code | The chat sidebar needs `CLAUDE_CODE_OAUTH_TOKEN`: runs `claude setup-token`, then paste the token (hidden while typing); it's saved to `~/.zshrc.local` (readable only by you), never into the config |
| Codex | Runs `codex login`; choose ChatGPT account or API key (`OPENAI_API_KEY`) |
| Default chat | Which AI `Space a o` starts with |
| Chat approvals | What chat agents may do without asking: *Ask* every time, *Auto* (reads, edits, safe commands) or *YOLO* (everything) ⭐ |
| Theme | The theme picker with live preview |
| C/C++ compilers | Compilers clangd may ask for their headers (`--query-driver`), e.g. an SDK's `~/.sdk*/**/*-g++` |
| Environment file names | Which files count as the project's environment file; first found wins |
| Weather (tmux) | City for the tmux status bar weather; empty turns it off |
| Settings file | `~/.config/sdsingh/settings.json`: your choices from this panel, kept outside the config so the config can be shared. Copy it to another machine to keep your choices |

Status icons: `✓` ok, `!` needs attention, `✗` missing, `·` information.

## Customising

**Add a key** in `lua/config/keymaps.lua`:

```lua
local map = vim.keymap.set
map("n", "<leader>yp", function() vim.fn.setreg("+", vim.fn.expand("%:p")) end, { desc = "Copy file path" })
```

**Remove a default key:** `vim.keymap.del("n", "<leader>`")`.

**Add a plugin:** create `lua/plugins/<name>.lua`:

```lua
return {
  { "author/plugin.nvim", opts = {}, keys = { { "<leader>xy", "<cmd>PluginCmd<cr>", desc = "Do it" } } },
}
```

**Startup code in your own files:** put autocommands at the top level of a file (or in `lua/config/autocmds.lua`), not in a plugin's `init = function()`. When several files configure the same plugin, lazy.nvim keeps only one `init`, and the others silently stop working.

**Turn on an extra:** `:LazyExtras` → move to the entry → `x` → restart Neovim.

**Make a new `Ctrl+Shift+<key>` work:** add a `sendInput` action in Windows Terminal that sends `\u001b[<code>;6u` (`<code>` is the lowercase letter's character code, e.g. `e` = 101), then map `<C-S-e>` in `keymaps.lua`.
