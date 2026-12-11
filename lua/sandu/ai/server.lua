--- Listens on a socket agent hooks can find.
---
--- Neovim's default socket path is random, so a hook has nothing to address. The
--- socket lives in this instance's run directory (short, and cleaned up on exit),
--- and a pointer file in the repo's git dir names it. Worktree git dirs nest deep
--- enough to blow past the 104-byte unix socket limit, so the socket cannot live
--- there itself.
local M = {}

local POINTER = "ai-review.sock-path"

--- Args:
---   run_dir: This instance's run directory.
---
--- Returns:
---   Socket path, or nil without a run directory.
function M.address(run_dir)
  if not run_dir or run_dir == "" then
    return nil
  end
  return vim.fs.joinpath(run_dir, "ai-review.sock")
end

--- Args:
---   git_dir: Absolute path to the repo's git dir, per-worktree for a worktree.
---
--- Returns:
---   Path of the file naming this repo's socket, or nil outside a repo.
function M.pointer(git_dir)
  if not git_dir or git_dir == "" then
    return nil
  end
  return vim.fs.joinpath(git_dir, POINTER)
end

--- Starts the socket and points this repo at it. The most recently started
--- instance in a repo owns the pointer.
function M.start()
  local result = vim.system({ "git", "rev-parse", "--absolute-git-dir" }, { text = true }):wait()
  if result.code ~= 0 then
    return
  end

  local pointer = M.pointer(vim.trim(result.stdout))
  local address = M.address(vim.fn.stdpath("run"))
  if not pointer or not address or not pcall(vim.fn.serverstart, address) then
    return
  end

  vim.fn.writefile({ address }, pointer)
  vim.api.nvim_create_autocmd("VimLeavePre", {
    desc = "Drop the ai-review pointer unless a newer instance took it",
    callback = function()
      if (vim.fn.readfile(pointer)[1] or "") == address then
        vim.fn.delete(pointer)
      end
    end,
  })
end

return M
