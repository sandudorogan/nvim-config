return {
  {
    "folke/which-key.nvim",
    optional = true,
    -- a function, not a table: lazy merges opts tables by list index, so a plain
    -- `spec` list here would silently drop the entries other files add
    opts = function(_, opts)
      opts.spec = vim.list_extend(opts.spec or {}, {
        { "<leader>j", group = "jump" },
      })
      return opts
    end,
  },
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = {
      modes = {
        search = {
          enabled = true,
        },
      },
    },
    keys = {
      {
        "<leader>jj",
        function()
          require("flash").jump()
        end,
        mode = { "n", "x", "o" },
        desc = "Jump",
      },
      {
        "<leader>jt",
        function()
          require("flash").treesitter()
        end,
        mode = { "n", "x", "o" },
        desc = "Treesitter jump",
      },
      {
        "<leader>jr",
        function()
          require("flash").remote()
        end,
        mode = "o",
        desc = "Remote jump",
      },
      {
        "<leader>js",
        function()
          require("flash").treesitter_search()
        end,
        mode = { "o", "x" },
        desc = "Treesitter search",
      },
    },
  },
}
