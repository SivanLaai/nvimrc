-- VimTeX compares main and output names case-sensitively. Project history,
-- SyncTeX and the command line can each use a different spelling on Windows.
local M = {}
local ffi = require("ffi")
ffi.cdef[[
  void * __stdcall OpenJobObjectA(uint32_t, int, const char *);
  int __stdcall CloseHandle(void *);
]]
local win = ffi.load("kernel32")
local worker = vim.api.nvim_get_runtime_file("lua/configs/latexmk_win.lua", false)[1]

local function key(path)
  return vim.fn.tolower(vim.fs.normalize(vim.uv.fs_realpath(path) or path))
end

local function use_shared_project()
  local main = vim.fn.eval("b:vimtex.tex")
  if main == "" or vim.fn.eval("get(get(b:, 'vimtex_local', {}), 'active', 0)") == 1 then
    return
  end
  local target = key(main)
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if buf ~= vim.api.nvim_get_current_buf() and vim.api.nvim_buf_is_loaded(buf) then
      local id = vim.b[buf].vimtex_id
      if id and id ~= vim.b.vimtex_id and vim.fn["vimtex#state#exists"](id) == 1 then
        local state = "vimtex#state#get(" .. id .. ")"
        if key(vim.fn.eval(state .. ".tex")) == target then
          -- Keep Vimscript dictionary identity, including its bound methods.
          vim.cmd("let b:vimtex = " .. state)
          vim.b.vimtex_id = id
          if vim.b.vimtex_local then
            vim.cmd("let b:vimtex_local.main_id = " .. id)
          end
          return
        end
      end
    end
  end
end

-- VimTeX runs the compiler through cmd.exe even when Neovim inherits Bash.
-- Match VimTeX's quoting and avoid double-escaping Windows path separators.
local function quote(path)
  return vim.fn["vimtex#util#shellescape"](vim.fs.normalize(path))
end

function M.attach()
  if vim.fn.exists("b:vimtex.compiler.get_engine") ~= 1 then
    return
  end
  use_shared_project()
  local main = vim.fn.eval("b:vimtex.tex")
  if main == "" then
    return
  end
  local name = "Local\\nvim-vimtex-" .. vim.fn.sha256(key(main))
  local command = table.concat({
    quote(vim.v.progpath), "-l", quote(worker),
    vim.fn.getpid(), name, quote(vim.fn.exepath("latexmk")),
  }, " ")
  vim.cmd("let b:vimtex.compiler.executable = " .. vim.fn.string(command))
  vim.cmd("let b:vimtex.compiler.watch_name = " .. vim.fn.string(name))
end

function M.busy()
  local name = vim.fn.eval("get(b:vimtex.compiler, 'watch_name', '')")
  if name == "" then
    return false
  end
  local handle = win.OpenJobObjectA(4, 0, name) -- JOB_OBJECT_QUERY
  if handle == nil then
    return false
  end
  win.CloseHandle(handle)
  return true
end

function M.setup(group)
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "VimtexEventInitPost",
    callback = M.attach,
  })
  -- VimTeX normally waits for a wipeout. :bdelete and :bunload also close
  -- files, whereas a hidden (still loaded) chapter should keep its watcher.
  vim.api.nvim_create_autocmd("BufUnload", {
    group = group,
    callback = function(ev)
      local id = vim.b[ev.buf].vimtex_id
      if not id or vim.bo[ev.buf].filetype ~= "tex" then return end
      vim.schedule(function()
        if vim.v.exiting ~= vim.NIL or vim.fn["vimtex#state#exists"](id) == 0 then return end
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
          if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == "tex" and vim.b[buf].vimtex_id == id then
            return
          end
        end
        vim.cmd("call vimtex#state#get(" .. id .. ").compiler.stop()")
      end)
    end,
  })
end

return M
