require("nvchad.configs.lspconfig").defaults()

-- -- read :h vim.lsp.config for changing options of lsp servers
-- -- local lspconfig = require "lspconfig"
local servers = require "configs.overrides".lspservers
-- lsps with default config
for _, lsp in ipairs(servers) do
  vim.lsp.enable(lsp)
end

local texmagic_opts = require "configs.texmagic"
local engine = require "configs.tex_engine"

-- A Texlab client can be shared by several papers in the same workspace.
vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "LspAttach" }, {
  group = vim.api.nvim_create_augroup("user_texlab_engine", { clear = true }),
  callback = function(event)
    if vim.bo[event.buf].filetype ~= "tex" or event.buf ~= vim.api.nvim_get_current_buf() then
      return
    end
    local build = texmagic_opts.engines[engine.current()]
    if not build then
      return
    end
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = event.buf, name = "texlab" })) do
      local settings = client.settings.texlab
      if not vim.deep_equal(settings.build, build) then
        settings.build = vim.deepcopy(build)
        client:notify("workspace/didChangeConfiguration", { settings = client.settings })
      end
    end
  end,
})

vim.lsp.config("texlab", {
  filetypes = { "tex", "bib" },
  before_init = function(_, config)
    if vim.bo.filetype ~= "tex" then
      return
    end

    local magic = require "texmagic"
    magic.setup(texmagic_opts)
    local build = texmagic_opts.engines[engine.current()] or (magic.magic_comments_found and magic.buildConfig)
    if build then
      config.settings.texlab.build = vim.deepcopy(build)
    end
  end,
  settings = {
    texlab = {
      build = texmagic_opts.engines.pdflatex,
      chktex = { onOpenAndSave = true },
      forwardSearch = {
        executable = "SumatraPDF.exe",
        args = { "-reuse-instance", "-forward-search", "%f", "%l", "%p" },
      },
    },
  },
})

vim.lsp.enable("texlab")

-- -- configs/lspconfig.lua
-- vim.api.nvim_create_autocmd("FileType", {
--   pattern = { "tex", "bib" },
--   callback = function()
--     -- 尝试获取 texmagic 引擎配置
--     local ok, texmagic = pcall(require, "texmagic")
--     if ok then
--       _G.TeXMagicBuildConfig = texmagic.get_engine()
--     end

--     -- 确保 texmagic 已经写好全局变量
--     if not _G.TeXMagicBuildConfig then
--       vim.notify("TeXMagicBuildConfig is nil, using default pdflatex", vim.log.levels.WARN)
--       -- 设置一个默认值防止后续报错，或者直接返回
--       local texmagic_config = require("configs.texmagic")
--       _G.TeXMagicBuildConfig = texmagic_config.engines.pdflatex
--     end

--     vim.lsp.config("texlab", {
--       settings = {
--         texlab = {
--           build = _G.TeXMagicBuildConfig,
--           forwardSearch = {
--             executable = "evince",
--             args = { "%p" },
--           },
--         },
--       },
--     })

--     -- ⚠️ 关键：现在才 enable
--     vim.lsp.enable("texlab")
--   end,
-- })
