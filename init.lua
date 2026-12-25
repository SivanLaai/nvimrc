vim.g.base46_cache = vim.fn.stdpath "data" .. "/base46/"
vim.g.mapleader = ","

-- A running WezTerm can pass down PATH from before Git was installed.
-- Recover only Git's directory, before lazy.nvim or Gitsigns can start Git.
if vim.fn.has("win32") == 1 and vim.fn.executable("git.exe") == 0 then
  local shell = vim.env.SystemRoot .. "/System32/WindowsPowerShell/v1.0/powershell.exe"
  local lookup = [[
    [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
    $env:Path = [Environment]::ExpandEnvironmentVariables(
      [Environment]::GetEnvironmentVariable('Path','Machine') + ';' +
      [Environment]::GetEnvironmentVariable('Path','User'))
    (Get-Command git.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
  ]]
  local ok, result = pcall(function()
    return vim.system({ shell, "-NoProfile", "-NonInteractive", "-Command", lookup }, { text = true }):wait(3000)
  end)
  if ok and result.code == 0 then
    local exe = vim.trim(result.stdout)
    if exe ~= "" and vim.fn.executable(exe) == 1 then
      vim.env.PATH = vim.fs.dirname(exe) .. ";" .. vim.env.PATH
    end
  end
end

-- bootstrap lazy and all plugins
local lazypath = vim.fn.stdpath "data" .. "/lazy/lazy.nvim"

if not vim.uv.fs_stat(lazypath) then
  local repo = "https://github.com/folke/lazy.nvim.git"
  vim.fn.system { "git", "clone", "--filter=blob:none", repo, "--branch=stable", lazypath }
end

vim.opt.rtp:prepend(lazypath)

local lazy_config = require "configs.lazy"

-- load plugins
require("lazy").setup({
  {
    "NvChad/NvChad",
    lazy = false,
    branch = "v2.5",
    import = "nvchad.plugins",
  },

  { import = "plugins" },
}, lazy_config)

-- load theme
dofile(vim.g.base46_cache .. "defaults")
dofile(vim.g.base46_cache .. "statusline")

require "options"
require "autocmds"

vim.schedule(function()
  require "mappings"
end)