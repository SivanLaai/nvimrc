local M = {}
local watch = vim.fn.has("win32") == 1 and require("configs.tex_watch")

local han = vim.regex("[㐀-䶿一-鿿]")
local names = { ["-pdf"] = "pdflatex", ["-xelatex"] = "xelatex", ["-lualatex"] = "lualatex" }
local xe_packages = { ctex = true, xecjk = true, fontspec = true, ["unicode-math"] = true }

-- CJKutf8 is also used in English IEEE templates and works with pdfLaTeX.
local function needs_xelatex(path)
  if vim.fn.filereadable(path) ~= 1 then
    return false
  end
  local text = table.concat(vim.fn.readfile(path), "\n")
  -- Strip comments but keep the text following an escaped percent sign.
  text = text:gsub("\\\\", " "):gsub("\\%%", " "):gsub("%%[^\n]*", "")
  text = text:match("^(.-)\\end%s*{document}") or text
  if han:match_str(text) then
    return true
  end
  text = text:lower():gsub("%s+", ""):gsub("%b[]", "")
  if text:find("\\documentclass{ctex", 1, true) or text:find("\\setcjk", 1, true) then
    return true
  end
  text = text:gsub("\\requirepackage{", "\\usepackage{")
  for packages in text:gmatch("\\usepackage{([^}]+)}") do
    for package_name in packages:gmatch("[^,]+") do
      if xe_packages[package_name] then
        return true
      end
    end
  end
  return false
end

local function detect()
  local root = vim.fn.eval("b:vimtex.root")
  local sources = vim.fn.eval("b:vimtex.get_sources({'refresh': v:true})")
  for _, source in ipairs(sources) do
    if needs_xelatex(vim.fs.joinpath(root, source)) then
      return "-xelatex"
    end
  end
  return "-pdf"
end

local function selected()
  return vim.fn.eval("get(get(b:, 'vimtex', {}), 'selected_engine', '')")
end

function M.current()
  return names[selected()]
end

local function refresh(initial)
  if vim.bo.filetype ~= "tex" or vim.fn.exists("b:vimtex.compiler.get_engine") ~= 1 then
    return
  end
  -- VimTeX resolves the main file's program directive and latexmkrc first.
  local native = vim.fn.eval("b:vimtex.compiler.get_engine()")
  local flag = native ~= "" and native or detect()
  local previous = selected()
  local restart = previous ~= "" and previous ~= flag
    and vim.fn.eval("b:vimtex.compiler.is_running() ? 1 : 0") == 1
  if restart then
    vim.fn["vimtex#compiler#stop"]()
  end

  -- The compiler belongs to the project and is shared by its included files.
  -- Never switch a global engine when moving between two open papers.
  vim.cmd("let b:vimtex.selected_engine = " .. vim.fn.string(flag))
  vim.cmd("let b:vimtex.compiler.options = copy(g:vimtex_compiler_latexmk.options)")
  if native == "" then
    vim.cmd("call add(b:vimtex.compiler.options, b:vimtex.selected_engine)")
  end

  if initial then
    vim.b.tex_start_pending = vim.g.vimtex_auto_compile == 1
  end
  if not restart and not (vim.b.tex_start_pending and vim.g.vimtex_auto_compile == 1) then
    return
  end
  local buf, id = vim.api.nvim_get_current_buf(), vim.b.vimtex_id
  local retries = 0
  local function start()
    if not vim.api.nvim_buf_is_loaded(buf) or vim.b[buf].vimtex_id ~= id then
      return
    end
    vim.api.nvim_buf_call(buf, function()
      if vim.fn.exists("b:vimtex") ~= 1 or vim.fn.eval("b:vimtex.is_compileable() ? 1 : 0") == 0 then
        return
      end
      local running = vim.fn.eval("b:vimtex.compiler.is_running() ? 1 : 0") == 1
      -- Windows may still be closing the previous job after a stop/restart.
      if watch and ((restart and running) or (not running and watch.busy())) then
        if retries < 10 then
          retries = retries + 1
          vim.defer_fn(start, 75)
        else
          vim.b.tex_start_pending = true
          vim.notify_once("VimTeX 已在编译这篇论文。原任务停止后，保存 .tex 文件即可接管。")
        end
        return
      end
      vim.b.tex_start_pending = false
      if not running then
        vim.fn["vimtex#compiler#start"]()
      end
    end)
  end
  vim.schedule(start)
end

function M.setup()
  -- Empty fallback lets us supply exactly one inferred flag in the project options.
  vim.g.vimtex_compiler_latexmk_engines = { _ = "" }
  local group = vim.api.nvim_create_augroup("user_vimtex", { clear = true })
  if watch then watch.setup(group) end
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "VimtexEventInitPost",
    callback = function() refresh(true) end,
  })
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = group,
    pattern = "*.tex",
    callback = function() refresh(false) end,
  })
end

return M
