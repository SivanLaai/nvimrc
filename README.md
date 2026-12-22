# 用 Neovim 写 LaTeX 论文

这套配置基于 [NvChad](https://github.com/NvChad/NvChad) 和 [NvChad Starter](https://github.com/NvChad/starter)。在 Windows 上用 WezTerm 打开 Neovim，VimTeX 负责持续编译，SumatraPDF 负责预览。英文默认用 pdfLaTeX，中文自动切到 XeLaTeX。

**已经配置好**就从下面的日常操作开始。**换电脑或首次安装**请先看[安装与恢复](#安装与恢复)和[设置反向搜索](#设置反向搜索)。

## 日常操作

1. 在论文目录里运行 `nvim main.tex`。接着上次写时，也可以直接打开 `nvim`，按 `,ql` 恢复最近一次会话。
2. 按 `i` 开始写，按 `Esc` 或连按 `jk` 回到普通模式。按 `Ctrl + S` 或输入 `:w` 回车保存。
3. 打开可编译的文档后，VimTeX 会启动 `latexmk`。首次成功编译后自动预览，后续保存会更新 PDF。新建的空文档先写好完整内容并保存。
4. **源码 → PDF** 在 WezTerm 里双击 `.tex` 正文即可定位，无需按 Ctrl。也可以按住 `Ctrl` 单击，或把光标移到目标行后运行 `:VimtexView`。
5. **PDF → 源码** 保持 Neovim 中的论文打开，在 SumatraPDF 中双击排版后的正文。反向搜索会定位到源码行，并尝试激活对应的 WezTerm 窗格和窗口。

在 `.tex` 中，双击用于跳转，单击定位光标，按住左键拖动可以选字。其他文件保留原有的双击行为。SyncTeX 根据最近一次编译结果定位，段落、公式和浮动图表可能只定位到附近的行。

## 找回项目、文件和窗口

前缀键是英文逗号 `,`。下表的按键在普通模式下依次输入。例如 `,fp` 是先按逗号，再按 `f`、`p`。大写 `S` 要按 `Shift + S`。

| 想做什么 | 按键 | 使用方法 |
| --- | --- | --- |
| 打开最近的项目 | `,fp` | 输入项目名，回车后继续选文件 |
| 找以前打开过的文件 | `,fo` | 按部分文件名或路径过滤历史记录 |
| 切换当前已打开的文件 | `,fb` | 在当前 Neovim 的缓冲区中选择 |
| 按名称找文件 | `,ff` | 搜索当前工作目录下的文件 |
| 在项目里搜正文 | `,fw` | 输入关键词，回车跳到匹配行 |
| 在当前文件里搜行 | `,fz` | 模糊匹配当前文件内容 |
| 恢复窗口和文件 | `,qs` / `,ql` | 分别恢复当前项目、最近一次保存的会话 |
| 选择其他会话 | `,qS` | 从保存过的会话中选择 |
| 本次退出时不更新会话 | `,qd` | 临时查看别的文件时可用 |
| 切换文件树 | `Ctrl + N` | 查看项目目录 |

只记得章节名时用 `,fo`。想恢复上次的分屏，用 `,ql` 或 `,qS`。会话按工作目录保存，并区分非默认 Git 分支。正常退出时至少要有一个已命名的文件。退出前仍需保存正文，可用 `:wa` 保存所有修改。

项目根目录通过 `.git`、`.latexmkrc`、`main.tex`、`Makefile`、`package.json`、`pyproject.toml` 或 `CMakeLists.txt` 识别。用 `:pwd` 检查搜索范围。多文件论文中，如果 VimTeX 找错主文件，可在章节文件首行写 `% !TeX root = ../main.tex`，路径相对于当前章节。

## 编译与预览

| 按键或命令 | 作用 |
| --- | --- |
| `,lc` 或 `:VimtexCompile` | 开始或停止持续编译。已经在监听时再按会停止 |
| `:VimtexCompileSS` | 单次编译 |
| `,lv` | 通过 Texlab 跳到 PDF 中的当前行，需要 Texlab 已连接 |
| `:VimtexView` | 通过 VimTeX 跳到 PDF 中的当前行，双击也使用这个命令 |
| `,lt` | 打开或收起论文目录，含章节、图表和待办事项 |
| `:VimtexStatus` / `:VimtexStop` | 查看编译状态或停止编译 |
| `:VimtexErrors` / `:VimtexInfo` | 查看编译错误或核对主文件与编译器信息 |

主文件为 `main.tex` 时，打开的是 `build/main.pdf`。请保留同目录下的 `main.synctex.gz`。直接打开项目根目录里的旧 PDF 可能导致双向定位失效。

### 如何选择引擎

状态栏文件名旁显示当前论文的引擎。打开或保存文档时，按照以下优先级选择。

1. 主文件开头的引擎指令优先。可选 `% !TeX program = pdflatex`、`% !TeX program = xelatex` 或 `% !TeX program = lualatex`，只写一条。
2. 没有指令时，VimTeX 检查 `latexmkrc` 中的 `$pdf_mode`。
3. 都未指定时，扫描主文件及 VimTeX 识别到的章节。非注释内容出现汉字，或使用 `ctex` 文档类、`ctex`、`xeCJK`、`fontspec`、`unicode-math` 宏包或 `\setCJK…` 命令时使用 XeLaTeX。其他情况默认 pdfLaTeX。

仅有中文注释或仅加载 `CJKutf8` 不会触发切换。投稿模板如果指定了引擎，建议在主文件中明确写出。切换引擎可能改变字体和断行，行距由论文模板、字体和排版命令共同决定。

## 安装与恢复

1. 安装 Git、Neovim、WezTerm、SumatraPDF、MiKTeX 或 TeX Live。确保有 `latexmk`、pdfLaTeX、XeLaTeX、SyncTeX 和所需宏包。中文示例需要 `ctex`。这套配置使用 `vim.lsp.config` 和 `vim.lsp.enable`，本机验证环境为 Neovim 0.14 开发版。
2. 安装 Perl、ripgrep 和 fd。Windows 上缺哪项就执行对应的命令，装好后重新打开 WezTerm。

```powershell
winget install -e --id StrawberryPerl.StrawberryPerl
winget install -e --id BurntSushi.ripgrep.MSVC
winget install -e --id sharkdp.fd
```

3. 确认工具所在目录已加入 `PATH`。在 PowerShell 中检查。

```powershell
Get-Command git, nvim, wezterm, SumatraPDF.exe, perl, rg, fd, latexmk, pdflatex, xelatex, synctex
```

4. 先备份已有的 Neovim 配置。把本仓库克隆或解压到 `%LOCALAPPDATA%\nvim`，确保 `init.lua` 就在该目录下。启动 `nvim`，等待插件安装完成。用 `:Lazy restore` 恢复 `lazy-lock.json` 锁定的版本，然后重启 Neovim。需要升级插件时再用 `:Lazy sync`，它也会清理未使用的插件并更新锁文件。
5. 在 `:Mason` 中检查 `texlab`，缺少时执行 `:MasonInstall texlab`。用 `:checkhealth vimtex` 检查编译和预览环境。

## 设置反向搜索

仓库提供 [C# 启动器](script/sumatra-inverse.cs) 和 [Lua 定位脚本](script/sumatra-inverse.lua)。首次安装或更新启动器源码后，在 PowerShell 中执行下面的命令。它使用 .NET Framework 的 C# 编译器生成无控制台窗口的启动器，并按本机路径打印两行设置。

```powershell
Set-Location (Join-Path $env:LOCALAPPDATA 'nvim')
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
& $csc /nologo /target:winexe /optimize+ /out:script\sumatra-inverse.exe script\sumatra-inverse.cs
if ($LASTEXITCODE -ne 0) { throw '启动器编译失败' }
$helper = (Resolve-Path '.\script\sumatra-inverse.exe').Path
$editor = (Get-Command nvim.exe -CommandType Application).Source
'EnableTeXEnhancements = true'
'InverseSearchCmdLine = "{0}" "{1}" "%f" %l' -f $helper, $editor
```

打开 SumatraPDF 的「设置 → 高级选项」，用输出的两行替换同名设置，缺少的项直接添加。保留双引号、`%f` 和小写的 `%l`，保存设置。让 `sumatra-inverse.exe` 与 `sumatra-inverse.lua` 保持在同一目录。更换安装路径后重新生成并更新这两项。

### 快速自测

在一个新目录里将以下内容保存为 `main.tex`，用 `nvim main.tex` 打开。确认状态栏显示 XeLaTeX，等待预览后，在两个窗口内分别双击正文，检查能否来回定位。把文档类改成 `article`，正文改成 `Hello, world!`，保存后应显示 pdfLaTeX。

```tex
\documentclass{ctexart}
\begin{document}
这是第一段文字。

双击这一段，检查反向搜索。
\end{document}
```

### 常见问题

- **保存后 PDF 没更新**　先看 `:VimtexStatus`，停止时按 `,lc`。有错误时用 `:VimtexErrors` 查看第一条错误，再检查 `build/main.log`。
- **双击源码没有跳转**　检查 `:set filetype?` 是否为 `tex`、`:set mouse?` 是否包含 `a`，再用 `:verbose nmap <2-LeftMouse>` 查看映射。试运行 `:VimtexView` 可区分鼠标问题和预览问题。
- **PDF 跳不回源码**　确认打开了本次编译的 PDF，且旁边有对应的 SyncTeX 文件。检查上面生成的两个绝对路径、启动器和 Lua 脚本，再确认论文仍在 Neovim 里打开。
- **已定位但窗口未切回**　从 WezTerm 内启动 Neovim，确认 `wezterm.exe` 在 `PATH` 中。定位时如果主动切到了其他应用，启动器会停止请求焦点。
- **项目列表为空或搜索报错**　先打开带有项目标记的文件，确认 `:pwd`，再检查 `:echo executable('rg')` 和 `:echo executable('fd')` 是否都返回 `1`。

## 配置文件

| 文件 | 修改内容 |
| --- | --- |
| [init.lua](init.lua) 和 [lua/mappings.lua](lua/mappings.lua) | 前缀键和自定义快捷键 |
| [lua/plugins/init.lua](lua/plugins/init.lua) 和 [lua/plugins/telescope.lua](lua/plugins/telescope.lua) | 插件、会话、项目识别规则 |
| [lua/configs/vimtex.lua](lua/configs/vimtex.lua) | 持续编译、输出目录、预览和目录窗口 |
| [lua/configs/tex_engine.lua](lua/configs/tex_engine.lua) 和 [lua/configs/tex_statusline.lua](lua/configs/tex_statusline.lua) | 编译引擎判断和状态栏显示 |
| [lua/configs/lspconfig.lua](lua/configs/lspconfig.lua) 和 [lua/configs/texmagic.lua](lua/configs/texmagic.lua) | Texlab 的构建与预览参数 |
| [after/ftplugin/tex.lua](after/ftplugin/tex.lua) | 仅对 LaTeX 文件生效的鼠标跳转 |
