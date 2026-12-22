local g = vim.g
-- g.vimtex_complete_enabled = 0
g.vimtex_mappings_enabled = 1

if vim.fn.has("win32") == 1 then
  g.vimtex_view_general_viewer = 'SumatraPDF'
  g.vimtex_view_general_options = '-reuse-instance -forward-search @tex @line @pdf'
end
if g.is_mac then
    g.vimtex_view_general_viewer = '/Applications/Skim.app/Contents/SharedSupport/displayline'
    g.vimtex_view_general_options = '-r @line @pdf @tex'

    g.vim.cmd([[
      augroup vimtex_mac
        autocmd!
        autocmd User VimtexEventCompileSuccess call UpdateSkim()
      augroup END

      " The following code is adapted from https://gist.github.com/skulumani/7ea00478c63193a832a6d3f2e661a536.
      function! UpdateSkim() abort
        let l:out = b:vimtex.out()
        let l:src_file_path = expand('%:p')
        let l:cmd = [g:vimtex_view_general_viewer, '-r']

        let l:cmd = [g:vimtex_view_general_viewer, '-r']

        if !empty(system('pgrep Skim'))
          call extend(l:cmd, ['-g'])
        endif

        call jobstart(l:cmd + [line('.'), l:out, l:src_file_path])
      endfunction
  ]])
end
g.vimtex_quickfix_open_on_warning = 0
--g.vimtex_compiler_method = 'latexrun'
g.vimtex_compiler_method = 'latexmk'
g.vimtex_compiler_latexmk = {
    out_dir= "build",
    options= {
      '-verbose',
      '-file-line-error',
      '-synctex=1',
      '-interaction=nonstopmode',
      "-bibfudge-",
    }
}

g.vimtex_view_automatic = 1
g.vimtex_auto_compile = g.vimtex_auto_compile or 1
require("configs.tex_engine").setup()

-- TOC settings
-- g.vimtex_toc_config = {
--         name = 'TOC',
--         layers = {'content', 'todo', 'include'},
--         resize = 1,
--         split_width = 30,
--         --split_pos = 'vert leftabove',
--         split_pos = 'vert leftabove',
--         -- rightbelow
--         todo_sorted = 0,
--         show_help = 0,
--         show_numbers = 1,
--         mode = 2,
--         }

vim.g.vimtex_toc_config = {
    name = 'TOC',
    -- 强烈建议加上 'figure' 和 'table'，在长篇文档中快速定位实验数据图表非常方便
    layers = { 'content', 'todo', 'include', 'figure', 'table' },
    -- mode = 2,
    resize = 0,
    split_width = 30,
    -- split_pos = 'vert rightbelow', -- 正确写法：停靠在屏幕最右侧
    split_pos = 'vert leftabove', -- 正确写法：停靠在屏幕最右侧
    todo_sorted = 0,
    show_help = 0,
    show_numbers = 1,

    -- -- 进阶体验优化项：
    -- fold_enable = 1,         -- 开启目录树的折叠功能，按 zc 收起，zo 展开
    hide_line_numbers = 1,   -- 隐藏侧边栏的行号，让目录界面看起来更干净整洁
    -- hotkeys_enabled = 1,     -- 开启快捷键映射
    -- hotkeys_leader='\\'
}
