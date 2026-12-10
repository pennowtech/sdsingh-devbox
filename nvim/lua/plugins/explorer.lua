-- File explorer like VS Code: show dot files/folders (.vscode, .zed, .sdsingh, .github …) and
-- git-ignored files (.envrc, build/ …, shown dimmed). Folders open only when clicked, so big
-- ignored folders cost nothing. Inside the explorer: H hides / shows dot files, I ignored files.
return {
  "folke/snacks.nvim",
  opts = {
    picker = {
      sources = {
        explorer = { hidden = true, ignored = true, exclude = { ".git" } },
      },
    },
  },
}
