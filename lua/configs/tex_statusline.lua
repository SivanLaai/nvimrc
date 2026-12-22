local M = {}

local labels = { pdflatex = "pdfLaTeX", xelatex = "XeLaTeX", lualatex = "LuaLaTeX" }

function M.label()
  if vim.bo.filetype ~= "tex" then
    return ""
  end

  local engine = require("configs.tex_engine").current()
  if not engine then
    -- A compiler started before engine detection was loaded still has its command.
    local cmd = vim.fn.eval("get(get(get(b:, 'vimtex', {}), 'compiler', {}), 'cmd', '')")
    if cmd:find(" -xelatex ", 1, true) then
      engine = "xelatex"
    elseif cmd:find(" -lualatex ", 1, true) then
      engine = "lualatex"
    elseif cmd:find(" -pdf ", 1, true) then
      engine = "pdflatex"
    end
  end
  return labels[engine] and (" " .. labels[engine] .. " ") or ""
end

function M.setup()
  local bar = require("nvconfig").ui.statusline
  bar.order = bar.order or { "mode", "file", "git", "%=", "lsp_msg", "%=", "diagnostics", "lsp", "cwd", "cursor" }
  if not vim.tbl_contains(bar.order, "tex_engine") then
    local file = vim.fn.index(bar.order, "file")
    table.insert(bar.order, file + 2, "tex_engine")
  end
  bar.modules = bar.modules or {}
  -- Evaluate in the window being drawn so each split shows its own project.
  bar.modules.tex_engine = "%#St_Lsp#%{v:lua.require'configs.tex_statusline'.label()}%*"
end

return M
