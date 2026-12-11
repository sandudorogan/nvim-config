local t = dofile(vim.fn.getcwd() .. "/tests/helper.lua")

t.run(function()
  local spec = t.load("lua/sandu/plugins/neovim/which-key.lua")

  assert(spec[1] == "folke/which-key.nvim", "expected which-key plugin spec")
  assert(type(spec.opts) == "function", "opts must append, not replace other files' spec entries")

  -- another plugin file already contributed a group; it has to survive
  local opts = spec.opts(nil, { spec = { { "<leader>g", group = "git" } } })

  local groups = {}
  for _, entry in ipairs(opts.spec) do
    groups[entry[1]] = entry.group
  end
  assert(groups["<leader>g"] == "git", "an existing group must not be dropped")
  assert(groups["<leader>o"] == "Open", "leader-o is labelled: " .. tostring(groups["<leader>o"]))

  -- icons resolve by matching a lowercased desc, so the rules must match the descs
  -- the AI keymaps actually set
  local descs = {
    ["Review agent changes"] = "🔍",
    ["Comment to agent on this change"] = "📝",
    ["Claude Code (auto)"] = "🤖",
    ["Codex (full-auto)"] = "🧪",
    ["Companion - 💬 Open AI chat"] = "💬",
  }

  for desc, expected in pairs(descs) do
    local matched
    for _, rule in ipairs(opts.icons.rules) do
      if not matched and desc:lower():find(rule.pattern) then
        matched = rule.icon
      end
    end
    assert(matched == expected, ("%q should icon as %s, got %s"):format(desc, expected, tostring(matched)))
  end
end)

t.run(function()
  -- every file that contributes which-key groups must append, or lazy's index-wise
  -- merge silently drops all but one of them
  local contributors = {
    ["lua/sandu/plugins/neovim/flash.lua"] = "<leader>j",
    ["lua/sandu/plugins/neovim/diffview.lua"] = "<leader>g",
    ["lua/sandu/plugins/neovim/dap.lua"] = "<leader>r",
  }

  for path, key in pairs(contributors) do
    local specs = t.load(path)
    local fragment
    for _, entry in ipairs(specs) do
      if entry[1] == "folke/which-key.nvim" then
        fragment = entry
      end
    end

    assert(fragment, path .. " should contribute a which-key group")
    assert(type(fragment.opts) == "function", path .. " must append its group, not replace")

    local opts = fragment.opts(nil, { spec = { { "<leader>zz", group = "sentinel" } } })
    local keys = {}
    for _, entry in ipairs(opts.spec) do
      keys[entry[1]] = entry.group
    end
    assert(keys["<leader>zz"] == "sentinel", path .. " dropped an existing group")
    assert(keys[key], path .. " lost its own group " .. key)
  end
end)

print("which_key_config_spec ok")
