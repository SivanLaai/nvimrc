require "nvchad.autocmds"

vim.api.nvim_create_autocmd("UIEnter", {
  group = vim.api.nvim_create_augroup("user_restore_session", { clear = true }),
  once = true,
  nested = true, -- let filetype plugins initialize for restored buffers
  callback = function()
    -- The built-in terminal UI may add --embed even for a plain nvim launch.
    local argv = vim.v.argv
    if #argv > 1 and not (#argv == 2 and argv[2] == "--embed") then
      return
    end
    -- Leave piped input and any existing startup buffer alone.
    if vim.api.nvim_buf_get_name(0) == "" and vim.bo.buftype == "" and not vim.bo.modified then
      require("persistence").load { last = true }
    end
  end,
})
