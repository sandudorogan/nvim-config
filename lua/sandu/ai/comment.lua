--- Send a review comment about the line under the cursor to the running agent.
---
--- The chat adapter answers questions but cannot touch the agent's branch. This
--- writes into the agent's terminal instead, so the agent makes the fix itself and
--- the Stop hook reopens the review.
local M = {}

--- Args:
---   terminals: List of `{ buf, name, channel }`.
---
--- Returns:
---   The most recently opened claude terminal, or nil when none is running.
function M.pick(terminals)
  local best

  for _, terminal in ipairs(terminals or {}) do
    if terminal.name:match("claude") and (not best or terminal.buf > best.buf) then
      best = terminal
    end
  end

  return best
end

--- Builds the one-line message the agent receives.
---
--- The message must stay on one line: a newline submits the prompt, which would cut
--- the note in half. Paths are absolute, because the agent's cwd is often the main
--- worktree while the file under review lives in another one.
---
--- Args:
---   path: Absolute path of the file.
---   first: First line of the comment.
---   last: Last line of the comment.
---   note: What to say, or nil when the prompt was cancelled.
---
--- Returns:
---   The message, or nil when there is nothing to say.
function M.format(path, first, last, note)
  local text = vim.trim((note or ""):gsub("%s+", " "))
  if text == "" then
    return nil
  end

  local where = (first == last) and tostring(first) or ("%d-%d"):format(first, last)
  return ("review comment on %s:%s — %s"):format(path, where, text)
end

--- Terminal buffers currently loaded, most recent last.
local function terminals()
  local found = {}

  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == "terminal" then
      table.insert(found, {
        buf = buf,
        name = vim.api.nvim_buf_get_name(buf),
        channel = vim.bo[buf].channel,
      })
    end
  end

  return found
end

--- Lines the comment covers, leaving visual mode when it was active.
local function selection()
  local mode = vim.fn.mode()

  if mode == "v" or mode == "V" or mode == "\22" then
    local anchor, cursor = vim.fn.line("v"), vim.fn.line(".")
    vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
    return math.min(anchor, cursor), math.max(anchor, cursor)
  end

  local line = vim.fn.line(".")
  return line, line
end

--- Asks for a note and sends it to the agent's terminal.
function M.send()
  local path = vim.api.nvim_buf_get_name(0)
  if path == "" then
    return vim.notify("ai-comment: this buffer has no file", vim.log.levels.WARN)
  end

  local agent = M.pick(terminals())
  if not agent or agent.channel <= 0 then
    return vim.notify("ai-comment: no claude terminal is running", vim.log.levels.WARN)
  end

  local first, last = selection()
  vim.ui.input({ prompt = ("Comment on %s:%d "):format(vim.fs.basename(path), first) }, function(note)
    local message = M.format(path, first, last, note)
    if not message then
      return
    end

    vim.fn.chansend(agent.channel, message .. "\r")
    vim.notify(("ai-comment: sent %s:%d"):format(vim.fs.basename(path), first))
  end)
end

function M.setup()
  vim.api.nvim_create_user_command("AiComment", M.send, { desc = "Send a review comment to the agent" })
  vim.keymap.set({ "n", "x" }, "<leader>an", M.send, { desc = "Comment to agent on this change" })
end

return M
