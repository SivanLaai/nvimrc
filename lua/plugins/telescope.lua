return {
  {
    "nvim-lua/plenary.nvim",
    init = function()
      -- Plenary's log, popup and border modules still use the old name.
      -- Set the alias before Telescope caches it on first load.
      if vim.nonnil and vim.F then
        vim.F.if_nil = vim.nonnil
      end
    end,
  },
  {
    "ahmedkhalf/project.nvim",
    lazy = false,
    main = "project_nvim",
    opts = {
      -- The LSP detector calls vim.lsp.buf_get_clients(), removed in newer Neovim.
      detection_methods = { "pattern" },
      patterns = { ".git", ".latexmkrc", "main.tex", "Makefile", "package.json", "pyproject.toml", "CMakeLists.txt" },
      show_hidden = true,
    },
  },
}
