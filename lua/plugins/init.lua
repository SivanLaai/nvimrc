local overrides = require("configs.overrides")
return {
  {
    "folke/persistence.nvim",
    lazy = false,
    opts = {},
    keys = {
      { "<leader>qs", function() require("persistence").load() end, desc = "Restore project session" },
      { "<leader>qS", function() require("persistence").select() end, desc = "Choose project session" },
      { "<leader>ql", function() require("persistence").load { last = true } end, desc = "Restore last session" },
      { "<leader>qd", function() require("persistence").stop() end, desc = "Stop saving session" },
    },
  },
  {
    "stevearc/conform.nvim",
    -- event = 'BufWritePre', -- uncomment for format on save
    opts = require "configs.conform",
  },
  {
    "jakewvincent/texmagic.nvim",
    ft = { "tex" },
  },
  {
  "mason-org/mason-lspconfig.nvim",
  opts = {
    ensure_installed = { "texlab" },
    handlers = {}, -- ⭐关键：禁止自动 setup
  },
  dependencies = {
    { "mason-org/mason.nvim", opts = {} },
  },
},
{
  "neovim/nvim-lspconfig",
  config = function()
    require("configs.lspconfig")
  end,
},

  -- Latex
  {
    lazy = false,
    "lervag/vimtex",
    init = function()
      require("configs.vimtex")
    end,
  },
   {
    "nvim-treesitter/nvim-treesitter",
    opts = overrides.treesitter,
  },

  {
    "nvim-tree/nvim-tree.lua",
    opts = overrides.nvimtree,
  },
  {
    --lazy = false,
    'stevearc/aerial.nvim',
    opts = {},
    -- 依赖的依赖，通常你已经装了 nvim-web-devicons
    dependencies = {
       "nvim-treesitter/nvim-treesitter",
       "nvim-tree/nvim-web-devicons"
    },
    config = function()
      require("aerial").setup({
        -- 默认倾向于优先使用 LSP 提取大纲，其次使用 Treesitter
        backends = { "lsp", "treesitter", "markdown", "asciidoc", "man"},
        layout = {
          max_width = { 40, 0.2 },
          width = 30,
          min_width = 10,
          default_direction = "right", -- 同样建议放在右侧
        },
      })
      -- 绑定快捷键
      vim.keymap.set("n", "<leader>a", "<cmd>AerialToggle!<CR>", { desc = "Toggle Aerial Outline" })
    end
  },
  -- {
  -- 	"nvim-treesitter/nvim-treesitter",
  -- 	opts = {
  -- 		ensure_installed = {
  -- 			"vim", "lua", "vimdoc",
  --      "html", "css"
  -- 		},
  -- 	},
  -- },
    -- Spectre Replace and Find
  {
    lazy = true,
    "nvim-pack/nvim-spectre",
    dependencies = {
      {
        "nvim-lua/plenary.nvim",
      },
    },
    opts = function()
      return require("configs.spectre")
    end,
    config = function(_, opts)
      require("spectre").setup(opts)
      -- require "custom.configs.spectre"
    end,
  },
  --   -- Uncomment if you want to re-enable which-key
  -- {
  --   "folke/which-key.nvim",
  --   enabled = true,
  -- },
  {
    "max397574/better-escape.nvim",
    event = "InsertEnter",
    config = function()
      require("better_escape").setup()
    end,
  },
  -- term
  -- {
  --   "NvChad/nvterm",
  --   init = require("core.utils").load_mappings "nvterm",
  --   opts = function()
  --     return require("configs.nvterm")
  --   end,
  --   config = function(_, opts)
  --     require "base46.term"
  --     require("nvterm").setup(opts)
  --   end,
  -- },
    -- Debug
  -- {
  --   lazy = false,
  --   "rcarriga/nvim-dap-ui",
  --   dependencies = {
  --     {
  --       "mfussenegger/nvim-dap",
  --       config = function()
  --         require("custom.configs.dap.init")
  --       end,
  --     },
  --   },
    -- Transparent
  -- {
  --   lazy = false,
  --   "tribela/vim-transparent",
  -- },
}
