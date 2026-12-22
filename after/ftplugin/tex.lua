-- Let Neovim place the cursor on wrapped lines, Unicode text and split windows.
for _, key in ipairs { "<2-LeftMouse>", "<C-LeftMouse>" } do
  vim.keymap.set({ "n", "i", "x" }, key, function()
    local pos = vim.fn.getmousepos()
    if pos.line == 0 or not vim.api.nvim_win_is_valid(pos.winid) then
      return "<LeftMouse>"
    end

    local buf = vim.api.nvim_win_get_buf(pos.winid)
    if vim.bo[buf].filetype ~= "tex" or vim.fn.exists(":VimtexView") ~= 2 then
      return key
    end
    -- The first click has already placed the cursor. Replaying the second
    -- press would also select the word and leave Neovim in Visual mode.
    local move = key == "<C-LeftMouse>" and "<LeftMouse>" or ""
    return move .. "<Cmd>VimtexView<CR>"
  end, { buffer = true, expr = true, silent = true, desc = "Show clicked LaTeX line in PDF" })
end
