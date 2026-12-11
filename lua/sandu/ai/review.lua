--- Review an agent's changes: a tab per changed file, a quickfix list of every hunk.
---
--- The changeset is measured against the base an agent hook stamps into
--- `ai-review-base` when the session starts, so unrelated dirty files stay out.
--- Files the agent creates are untracked, and `git diff` never reports those, so the
--- hook also stamps the untracked set and anything new since counts as a change.
---
--- An agent often works in a worktree while the session's cwd stays in the main one,
--- so a review can target a root other than the one Neovim sits in. Such a worktree
--- has no stamp of its own, and its base becomes the point it forked from, which
--- shows the branch's committed and uncommitted work together.
local M = {}

local BASE_STAMP = "ai-review-base"
local UNTRACKED_STAMP = "ai-review-untracked"

local run = 0
local last_state = {}

local function git(args, cwd)
  local result = vim.system(vim.list_extend({ "git" }, args), { cwd = cwd, text = true }):wait()
  return result.code == 0 and result.stdout or nil
end

local function lines(text)
  return vim.split(vim.trim(text or ""), "\n", { plain = true, trimempty = true })
end

--- Turns `git diff -U0` output into quickfix entries and a list of files worth opening.
---
--- Args:
---   diff: Raw diff text.
---
--- Returns:
---   Table with `items` (one entry per hunk, positioned on the new side), `files`
---   (repo-relative, deleted files excluded, first-seen order) and `first_lnum`.
function M.parse(diff)
  local items, files, seen, first_lnum = {}, {}, {}, {}
  local header, old_path, path, deleted, hunk = false, nil, nil, false, nil

  local function flush()
    if not hunk then
      return
    end
    local text = hunk.added or (hunk.removed and "- " .. hunk.removed) or "changed"
    table.insert(items, {
      filename = hunk.path,
      lnum = hunk.lnum,
      col = 1,
      text = hunk.deleted and "deleted" or text,
      deleted = hunk.deleted or nil,
    })
    hunk = nil
  end

  for line in vim.gsplit(diff or "", "\n", { plain = true }) do
    if line:match("^diff %-%-git ") then
      flush()
      header, old_path, path, deleted = true, nil, nil, false
    elseif header and line:match("^%-%-%- ") then
      old_path = line:sub(5):gsub("^a/", "")
    elseif header and line:match("^%+%+%+ ") then
      local new_path = line:sub(5)
      deleted = new_path == "/dev/null"
      path = deleted and old_path or (new_path:gsub("^b/", ""))
    elseif line:match("^@@") then
      flush()
      header = false
      hunk = {
        path = path,
        lnum = math.max(tonumber(line:match("^@@ %-%S+ %+(%d+)")) or 1, 1),
        deleted = deleted,
      }
      if path and not seen[path] then
        seen[path] = true
        first_lnum[path] = hunk.lnum
        if not deleted then
          table.insert(files, path)
        end
      end
    elseif hunk and line:match("^%+") then
      hunk.added = hunk.added or vim.trim(line:sub(2))
    elseif hunk and line:match("^%-") then
      hunk.removed = hunk.removed or vim.trim(line:sub(2))
    end
  end
  flush()

  return { items = items, files = files, first_lnum = first_lnum }
end

--- Args:
---   current: Untracked paths right now.
---   baseline: Untracked paths when the session started.
---
--- Returns:
---   Paths that appeared since the base, in `current` order.
function M.new_files(current, baseline)
  local known = {}
  for _, path in ipairs(baseline or {}) do
    known[path] = true
  end

  return vim.tbl_filter(function(path)
    return not known[path]
  end, current or {})
end

local function repo(root)
  local toplevel = git({ "rev-parse", "--show-toplevel" }, root)
  local git_dir = git({ "rev-parse", "--absolute-git-dir" }, root)
  return toplevel and git_dir and { root = vim.trim(toplevel), git_dir = vim.trim(git_dir) } or nil
end

local function stamp(git_dir, name)
  local path = vim.fs.joinpath(git_dir, name)
  return vim.fn.filereadable(path) == 1 and vim.fn.readfile(path) or {}
end

--- The commit two worktrees forked from, which for one worktree is its own HEAD.
local function fork_point(mine, theirs)
  local a = git({ "rev-parse", "HEAD" }, mine)
  local b = git({ "rev-parse", "HEAD" }, theirs)
  if not a or not b then
    return nil
  end

  local base = git({ "merge-base", vim.trim(a), vim.trim(b) }, mine)
  return base and vim.trim(base) or nil
end

--- Reads the base commit an agent hook stamped.
---
--- Returns:
---   The stamped commit, or nil when no hook has stamped this root.
function M.base(git_dir)
  local first = stamp(git_dir, BASE_STAMP)[1]
  return (first and vim.trim(first) ~= "") and vim.trim(first) or nil
end

--- Collects the changeset for a root.
---
--- Args:
---   unified: Context lines to include, 0 for hunk headers only.
---   target: Worktree root to review, defaulting to the one Neovim sits in.
---
--- Returns:
---   Table with `root`, `base`, `diff` (nil when git fails), `new_files` and
---   `foreign` (true when reviewing a root other than Neovim's), or nil outside
---   a repo.
function M.changes(unified, target)
  local mine = repo()
  if not mine then
    return nil
  end

  local info = target and repo(target) or mine
  if not info then
    return nil
  end

  local base = M.base(info.git_dir) or fork_point(mine.root, info.root) or "HEAD"
  local untracked = git({ "ls-files", "--others", "--exclude-standard" }, info.root)

  return {
    root = info.root,
    base = base,
    diff = git({ "diff", "-U" .. (unified or 0), "--no-color", base, "--" }, info.root),
    new_files = M.new_files(lines(untracked), stamp(info.git_dir, UNTRACKED_STAMP)),
    foreign = info.root ~= mine.root,
  }
end

local function close_stale_tabs(current)
  for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
    local ok, id = pcall(vim.api.nvim_tabpage_get_var, tab, "ai_review")
    if ok and id ~= current and vim.api.nvim_tabpage_is_valid(tab) then
      pcall(vim.cmd, vim.api.nvim_tabpage_get_number(tab) .. "tabclose")
    end
  end
end

--- Opens a changeset: a tab per changed file on its first hunk, plus a quickfix
--- list holding every hunk so `]q` walks the whole changeset.
---
--- Args:
---   opts: Optional table. `force` rebuilds an unchanged set, `target` reviews
---     another worktree.
function M.open(opts)
  opts = opts or {}

  local changes = M.changes(0, opts.target)
  if not changes then
    return vim.notify("ai-review: not a git repo", vim.log.levels.WARN)
  end
  if not changes.diff then
    return vim.notify("ai-review: cannot diff against " .. changes.base, vim.log.levels.WARN)
  end

  local state = changes.diff .. table.concat(changes.new_files, "\n")
  if state == last_state[changes.root] and not opts.force then
    return
  end
  last_state[changes.root] = state

  local parsed = M.parse(changes.diff)
  for _, path in ipairs(changes.new_files) do
    table.insert(parsed.files, path)
    parsed.first_lnum[path] = 1
    table.insert(parsed.items, { filename = path, lnum = 1, col = 1, text = "new file" })
  end

  local where = changes.foreign and (" in " .. vim.fs.basename(changes.root)) or ""
  if #parsed.items == 0 then
    return vim.notify(("ai-review: no changes%s since %s"):format(where, changes.base:sub(1, 7)))
  end

  vim.cmd.checktime()

  run = run + 1
  local id, first = run, nil
  for _, path in ipairs(parsed.files) do
    vim.cmd.tabedit(vim.fn.fnameescape(vim.fs.joinpath(changes.root, path)))
    vim.t.ai_review = id
    first = first or vim.api.nvim_get_current_tabpage()
    local lnum = math.min(parsed.first_lnum[path], vim.api.nvim_buf_line_count(0))
    vim.api.nvim_win_set_cursor(0, { math.max(lnum, 1), 0 })
    vim.cmd("normal! zz")
  end
  close_stale_tabs(id)

  for _, item in ipairs(parsed.items) do
    item.filename = vim.fs.joinpath(changes.root, item.filename)
  end
  vim.fn.setqflist({}, "r", {
    title = ("ai review%s · %s · %d hunks"):format(where, changes.base:sub(1, 7), #parsed.items),
    items = parsed.items,
  })

  if first then
    vim.api.nvim_set_current_tabpage(first)
    vim.cmd("botright copen 8")
    vim.cmd("wincmd p")
  end
end

M.review = M.open

function M.setup()
  vim.api.nvim_create_user_command("AiReview", function(cmd)
    M.review({ force = cmd.bang, target = cmd.args ~= "" and vim.fn.expand(cmd.args) or nil })
  end, {
    bang = true,
    nargs = "?",
    complete = "dir",
    desc = "Review the agent's changes (! rebuilds an unchanged set, {dir} targets a worktree)",
  })

  vim.keymap.set("n", "<leader>ar", "<cmd>AiReview!<CR>", { desc = "Review agent changes" })
end

return M
