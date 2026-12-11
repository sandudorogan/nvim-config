local t = dofile(vim.fn.getcwd() .. "/tests/helper.lua")

t.run(function()
  local comment = t.load("lua/sandu/ai/comment.lua")

  local terminals = {
    { buf = 4, name = "term://~//900:codex --full-auto", channel = 2 },
    { buf = 7, name = "term://~//26933:claude --permission-mode auto --continue", channel = 3 },
    { buf = 9, name = "term://~//31000:claude", channel = 5 },
    { buf = 2, name = "term://~//100:lazygit", channel = 1 },
  }

  local picked = comment.pick(terminals)
  assert(picked, "expected a claude terminal")
  assert(picked.buf == 9, "picks the most recent claude terminal, got buf " .. tostring(picked.buf))

  local only_codex = comment.pick({ terminals[1], terminals[4] })
  assert(only_codex == nil, "codex is not claude")
  assert(comment.pick({}) == nil, "no terminals, no channel")
end)

t.run(function()
  local comment = t.load("lua/sandu/ai/comment.lua")

  local one = comment.format("/w/iprally/api/core.clj", 143, 143, "  this swallows the error  ")
  assert(one == "review comment on /w/iprally/api/core.clj:143 — this swallows the error", "single line: " .. one)

  local many = comment.format("/w/x.lua", 20, 26, "extract this")
  assert(many == "review comment on /w/x.lua:20-26 — extract this", "range: " .. many)

  -- a newline would submit the prompt early, so the note must stay on one line
  local pasted = comment.format("/w/x.lua", 1, 1, "first thought\nsecond thought")
  assert(pasted == "review comment on /w/x.lua:1 — first thought second thought", "collapsed: " .. pasted)

  assert(comment.format("/w/x.lua", 1, 1, "   ") == nil, "an empty note sends nothing")
  assert(comment.format("/w/x.lua", 1, 1, nil) == nil, "a cancelled prompt sends nothing")
end)

print("ai_comment_spec ok")
