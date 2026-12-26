-- clangd, including cross-compiled projects (Yocto / SDK toolchains).
-- compile_commands.json may point at a cross-compiler (e.g. x86_64-poky-linux-g++);
-- --query-driver lets clangd ask that compiler for its C++ std headers.
-- Without it you get "'chrono' file not found", "unknown type name", "no template named 'vector'".
-- The compiler list comes from your settings (Space P → C/C++ compilers).
local drivers = {}
for _, glob in ipairs(require("config.settings").get("cpp.query_driver") or {}) do
  -- only ~ is expanded: the * / ** patterns are for clangd (vim.fn.expand would turn them into file names)
  table.insert(drivers, (glob:gsub("^~", vim.env.HOME)))
end
drivers = table.concat(drivers, ",")

-- Where's the build database (compile_commands.json)? clangd only looks in the source's
-- parent folders and in build/. CMake presets put it in build/<preset>/ and git worktrees
-- don't get the root symlink, so without this clangd falls back to a generic command:
-- no SDK sysroot -> "'boost/…' file not found", host C++ headers -> std:: errors.
-- The main checkout's database names the main checkout's files and include folders, so in a
-- worktree "go to definition" would land in the main checkout's copy of a header. Use a copy
-- with the source paths moved to the worktree (the build folder stays the main one: generated
-- headers like ui_*.h / moc files only exist there). Kept in Neovim's cache, not the repo.
local function worktree_db(db, main, root)
  local dir = vim.fn.stdpath("cache") .. "/clangd-db/" .. vim.fn.sha256(root):sub(1, 16)
  local out = dir .. "/compile_commands.json"
  local src, dst = vim.uv.fs_stat(db), vim.uv.fs_stat(out)
  if dst and src and dst.mtime.sec >= src.mtime.sec then return dir end
  local f = io.open(db)
  if not f then return vim.fs.dirname(db) end
  local text = f:read("*a")
  f:close()
  local prefix = main .. "/"
  text = text:gsub(vim.pesc(prefix) .. "([^\"%s]*)", function(rest)
    if rest:match("^build/") or rest:match("^build$") then return prefix .. rest end
    return root .. "/" .. rest
  end)
  vim.fn.mkdir(dir, "p")
  local w = io.open(out, "w")
  if not w then return vim.fs.dirname(db) end
  w:write(text)
  w:close()
  return dir
end

local function compile_db_dir(root)
  if not root or vim.uv.fs_stat(root .. "/compile_commands.json") or vim.uv.fs_stat(root .. "/build/compile_commands.json") then
    return nil -- clangd finds these itself
  end
  local newest, newest_time
  for _, file in ipairs(vim.fn.glob(root .. "/build/*/compile_commands.json", false, true)) do
    local st = vim.uv.fs_stat(file)
    if st and (not newest_time or st.mtime.sec > newest_time) then newest, newest_time = file, st.mtime.sec end
  end
  if newest then return vim.fs.dirname(newest) end
  -- a worktree that hasn't been built yet: borrow the main checkout's database (best guess)
  local common = vim.fn.systemlist({ "git", "-C", root, "rev-parse", "--path-format=absolute", "--git-common-dir" })[1]
  local main = vim.v.shell_error == 0 and common and vim.fs.dirname(common) or nil
  if main and main ~= root then
    local db = vim.uv.fs_realpath(main .. "/compile_commands.json")
    if db then return worktree_db(db, main, root) end
  end
end

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        clangd = {
          cmd = {
            "clangd",
            "--background-index",
            "--clang-tidy",
            "--header-insertion=iwyu",
            "--completion-style=detailed",
            "--function-arg-placeholders",
            "--fallback-style=llvm",
            "--query-driver=" .. drivers,
            -- memory: keep precompiled headers on disk, not in RAM (often the biggest share),
            -- and index the project at low priority with fewer threads
            "--pch-storage=disk",
            "--background-index-priority=low",
            "-j=4",
          },
          before_init = function(params, config)
            local dir = compile_db_dir(config.root_dir)
            if dir then
              params.initializationOptions = vim.tbl_extend("force", params.initializationOptions or {},
                { compilationDatabasePath = dir })
            end
          end,
        },
      },
    },
  },
}
