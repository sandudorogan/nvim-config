return {
  "folke/which-key.nvim",
  event = "VeryLazy",
  init = function()
    vim.o.timeout = true
    vim.o.timeoutlen = 500
  end,
  -- a function, not a table: other plugin files contribute `spec` entries too, and
  -- lazy merges opts tables by list index, which would drop theirs
  opts = function(_, opts)
    opts.spec = vim.list_extend(opts.spec or {}, {
      { "<leader>o", group = "Open" },
    })

    -- Matched against a lowercased desc, first rule wins, so keep these ordered from
    -- specific to general. User rules are checked before which-key's built-in ones.
    opts.icons = vim.tbl_deep_extend("force", opts.icons or {}, {
      rules = {
        { pattern = "review agent", icon = "🔍", color = "green" },
        { pattern = "comment to agent", icon = "📝", color = "yellow" },
        { pattern = "claude", icon = "🤖", color = "purple" },
        { pattern = "codex", icon = "🧪", color = "orange" },
        { pattern = "companion", icon = "💬", color = "cyan" },
      },
    })

    return opts
  end,
}
