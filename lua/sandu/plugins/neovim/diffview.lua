return {
  {
    "folke/which-key.nvim",
    optional = true,
    -- a function, not a table: lazy merges opts tables by list index, so a plain
    -- `spec` list here would silently drop the entries other files add
    opts = function(_, opts)
      opts.spec = vim.list_extend(opts.spec or {}, {
        { "<leader>g", group = "git" },
      })
      return opts
    end,
  },
  {
    "sindrets/diffview.nvim",
    cmd = {
      "DiffviewOpen",
      "DiffviewClose",
      "DiffviewFileHistory",
    },
    dependencies = {
      "nvim-lua/plenary.nvim",
    },
    opts = {
      enhanced_diff_hl = true,
      use_icons = true,
    },
    keys = {
      { "<leader>go", "<cmd>DiffviewOpen<CR>", desc = "Open git diff" },
      { "<leader>gq", "<cmd>DiffviewClose<CR>", desc = "Close git diff" },
      { "<leader>gf", "<cmd>DiffviewFileHistory %<CR>", desc = "Current file history" },
      { "<leader>gF", "<cmd>DiffviewFileHistory<CR>", desc = "Repo file history" },
    },
  },
}
