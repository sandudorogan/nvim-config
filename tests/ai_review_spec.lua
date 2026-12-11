local t = dofile(vim.fn.getcwd() .. "/tests/helper.lua")

local DIFF = table.concat({
  "diff --git a/lua/core.lua b/lua/core.lua",
  "index 1111111..2222222 100644",
  "--- a/lua/core.lua",
  "+++ b/lua/core.lua",
  "@@ -42,0 +43,2 @@ function M.run(opts)",
  "+  opts = opts or {}",
  "+  local ok = true",
  "@@ -60 +62 @@ end",
  "-  return nil",
  "+  return ok",
  "diff --git a/lua/new.lua b/lua/new.lua",
  "new file mode 100644",
  "index 0000000..3333333",
  "--- /dev/null",
  "+++ b/lua/new.lua",
  "@@ -0,0 +1,3 @@",
  "+local M = {}",
  "+return M",
  "diff --git a/lua/old.lua b/lua/old.lua",
  "deleted file mode 100644",
  "index 4444444..0000000",
  "--- a/lua/old.lua",
  "+++ /dev/null",
  "@@ -1,2 +0,0 @@",
  "-local M = {}",
  "-return M",
  "diff --git a/lua/trim.lua b/lua/trim.lua",
  "index 5555555..6666666 100644",
  "--- a/lua/trim.lua",
  "+++ b/lua/trim.lua",
  "@@ -10,2 +10,0 @@ local x = 1",
  "-local gone = true",
  "-local also = true",
}, "\n")

t.run(function()
  local review = t.load("lua/sandu/ai/review.lua")

  local parsed = review.parse(DIFF)
  local items, files = parsed.items, parsed.files

  local function at(i)
    return items[i] or {}
  end

  assert(#items == 5, "expected 5 hunk entries, got " .. #items)

  assert(at(1).filename == "lua/core.lua", "hunk 1 filename: " .. tostring(at(1).filename))
  assert(at(1).lnum == 43, "hunk 1 lnum should come from the new side: " .. tostring(at(1).lnum))
  assert(at(1).text == "opts = opts or {}", "hunk 1 text: " .. tostring(at(1).text))

  assert(at(2).lnum == 62, "hunk 2 must parse @@ headers with no comma count: " .. tostring(at(2).lnum))
  assert(at(2).text == "return ok", "hunk 2 prefers the added line: " .. tostring(at(2).text))

  assert(at(3).filename == "lua/new.lua", "hunk 3 new file: " .. tostring(at(3).filename))
  assert(at(3).lnum == 1, "hunk 3 lnum: " .. tostring(at(3).lnum))

  assert(at(4).filename == "lua/old.lua", "hunk 4 takes the old path: " .. tostring(at(4).filename))
  assert(at(4).lnum == 1, "hunk 4 clamps 0 to 1: " .. tostring(at(4).lnum))
  assert(at(4).deleted == true, "hunk 4 flagged deleted")
  assert(at(4).text == "deleted", "hunk 4 text: " .. tostring(at(4).text))

  assert(at(5).filename == "lua/trim.lua", "hunk 5 filename: " .. tostring(at(5).filename))
  assert(at(5).lnum == 10, "hunk 5 clamps a +10,0 deletion to 10: " .. tostring(at(5).lnum))
  assert(at(5).text == "- local gone = true", "hunk 5 falls back to the removed line: " .. tostring(at(5).text))

  assert(#files == 3, "expected 3 openable files, got " .. #files)
  assert(files[1] == "lua/core.lua", "files[1]: " .. tostring(files[1]))
  assert(files[2] == "lua/new.lua", "files[2]: " .. tostring(files[2]))
  assert(files[3] == "lua/trim.lua", "deleted files must not get a tab: " .. tostring(files[3]))

  local empty = review.parse("")
  assert(#empty.items == 0 and #empty.files == 0, "empty diff yields nothing")
end)

t.run(function()
  local review = t.load("lua/sandu/ai/review.lua")

  local renamed = review.parse(table.concat({
    "diff --git a/old/name.lua b/new/name.lua",
    "similarity index 90%",
    "rename from old/name.lua",
    "rename to new/name.lua",
    "--- a/old/name.lua",
    "+++ b/new/name.lua",
    "@@ -3 +3 @@ local M = {}",
    "-local a = 1",
    "+local a = 2",
  }, "\n"))

  assert(renamed.files[1] == "new/name.lua", "renames follow the new path: " .. tostring(renamed.files[1]))
  assert(renamed.items[1].lnum == 3, "rename hunk lnum: " .. tostring(renamed.items[1].lnum))
end)

t.run(function()
  local review = t.load("lua/sandu/ai/review.lua")

  local tricky = review.parse(table.concat({
    "diff --git a/doc.md b/doc.md",
    "--- a/doc.md",
    "+++ b/doc.md",
    "@@ -1 +1 @@ heading",
    "---- four dashes stay content",
    "++++ four pluses stay content",
  }, "\n"))

  assert(#tricky.files == 1, "content lines must not be read as file headers")
  assert(
    tricky.items[1].text == "+++ four pluses stay content",
    "added content kept: " .. tostring(tricky.items[1].text)
  )
end)

t.run(function()
  local server = t.load("lua/sandu/ai/server.lua")

  assert(
    server.address("/run/nvim.me/aBcDeF") == "/run/nvim.me/aBcDeF/ai-review.sock",
    "socket lives in the run dir: " .. tostring(server.address("/run/nvim.me/aBcDeF"))
  )
  assert(server.address("") == nil, "no run dir, no socket")

  local deep = "/Users/someone/workdir/iprally/.git/worktrees/feature+ppr-139-g5-py-pushed-workflows"
  assert(
    server.pointer(deep) == deep .. "/ai-review.sock-path",
    "pointer sits in the worktree git dir: " .. tostring(server.pointer(deep))
  )
  assert(server.pointer("") == nil, "no git dir, no pointer")

  -- the pointer may be any length; the socket it names must clear the unix limit
  assert(#server.address(vim.fn.stdpath("run")) <= 104, "socket path must fit in sun_path")
end)

t.run(function()
  local review = t.load("lua/sandu/ai/review.lua")
  review.setup()

  assert(vim.fn.exists(":AiReview") == 2, "setup registers :AiReview")

  local map = vim.fn.maparg("<leader>ar", "n", false, true)
  assert(map.rhs == "<cmd>AiReview!<CR>", "leader-ar forces a rebuild: " .. tostring(map.rhs))
end)

t.run(function()
  local review = t.load("lua/sandu/ai/review.lua")

  local created = review.new_files(
    { "docs/pre-existing.md", "lua/fresh.lua", "lua/also-fresh.lua" },
    { "docs/pre-existing.md" }
  )

  assert(#created == 2, "only files that appeared since the base count, got " .. #created)
  assert(created[1] == "lua/fresh.lua", "created[1]: " .. tostring(created[1]))
  assert(created[2] == "lua/also-fresh.lua", "created[2]: " .. tostring(created[2]))

  assert(#review.new_files({}, {}) == 0, "nothing untracked, nothing new")
  assert(#review.new_files({ "a.lua" }, nil) == 1, "a missing baseline treats untracked as new")
end)

print("ai_review_spec ok")
