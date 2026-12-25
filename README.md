# 用 Neovim 写 LaTeX 论文

这套配置基于 [NvChad](https://github.com/NvChad/NvChad) 和 [NvChad Starter](https://github.com/NvChad/starter)。在 Windows 上用 WezTerm 打开 Neovim，VimTeX 负责持续编译，SumatraPDF 负责预览。英文默认用 pdfLaTeX，中文自动切到 XeLaTeX。

**已经配置好**就从下面的日常操作开始。**换电脑或首次安装**请先看 [Windows 一键安装](#windows-一键安装)。

## 日常操作

1. 在任意目录直接运行 `nvim`，会自动恢复上次正常退出时保存的项目目录、文件和分屏。第一次启动还没有会话时，会打开空白缓冲区。
2. 按 `i` 开始写，按 `Esc` 或连按 `jk` 回到普通模式。按 `Ctrl + S` 或输入 `:w` 回车保存。
3. 打开可编译的文档后，VimTeX 会启动 `latexmk`。首次成功编译后自动预览，后续保存会更新 PDF。新建的空文档先写好完整内容并保存。
4. **源码 → PDF** 在 WezTerm 里双击 `.tex` 正文即可定位，无需按 Ctrl。也可以按住 `Ctrl` 单击，或把光标移到目标行后运行 `:VimtexView`。
5. **PDF → 源码** 保持 Neovim 中的论文打开，在 SumatraPDF 中双击排版后的正文。反向搜索会定位到源码行，并尝试激活对应的 WezTerm 窗格和窗口。如果从 MSYS2 Bash 和 CMD 同时打开同一篇论文，优先跳回正在编译它的窗口。都没有在编译时，优先选择最近注册且包含该源码文件的 Neovim 实例。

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

直接运行 `nvim` 会恢复最近保存的会话。要打开其他论文，运行 `nvim main.tex`、`nvim .` 或启动后按 `,fp` 选择项目。指定文件、目录、会话或启动命令时，以及通过管道传入正文或使用 `--headless` 时，都会跳过自动恢复。

会话按工作目录保存，并区分非默认 Git 分支。退出前至少保留一个已命名的文件。用 `:wqa` 保存修改并正常退出，下次启动即可接着写。临时查看其他文件时，按 `,qd` 可以让这次退出不更新会话。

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

### Windows 上的自动编译与退出

- **同一篇论文共用一个任务**　按主文件的完整路径识别论文。通过最近项目、会话或反向搜索打开时，`E:\Paper\main.tex` 和 `e:\paper\main.tex` 共用同一个 `latexmk`。不同目录里的同名论文可以同时编译。
- **在两个 Neovim 中打开同一篇论文**　先启动编译的实例负责监听。两个窗口保存到磁盘的修改都会被它检测到。`:VimtexStatus` 只显示当前实例的任务。要换到另一个实例编译，先在原实例运行 `:VimtexStop` 或退出，再在另一个实例保存 `.tex`，或按 `,lc` 启动。
- **关闭论文**　用 `:bdelete` 关闭文件。最后一个关联的 LaTeX 缓冲区卸载后，持续编译自动停止。切换到其他文件、隐藏缓冲区或只关闭分屏时，只要还有已加载的论文章节，编译就会继续。用 `:ls` 查看缓冲区，想保留文件并暂停编译可用 `:VimtexStop`。
- **在任务管理器里检查**　同一组里可以同时看到后台运行的 `nvim.exe -l`（运行 `latexmk_win.lua`）、`latexmk.exe` 和 `perl.exe`。它们共同完成一次持续编译。用 `:VimtexStatus!` 查看当前编辑器管理的所有论文。
- **退出编辑器**　每个编译任务由独立的 Windows 作业对象管理。退出 Neovim 或编辑器意外终止时，会清理这个任务的 `latexmk`、Perl 和编译子进程。SumatraPDF 保持打开。手动从终端运行的编译命令不在管理范围内，请避免同时向同一个 `build` 目录编译同一篇论文。
- **更新参考文献**　保存已引用的 `.bib` 后，`latexmk` 会按需运行 BibTeX 并重新生成 PDF。若文献编号仍为 `[?]`，先确认负责监听的窗口和 `:VimtexInfo` 中的主文件，再检查 `build/main.blg`（BibTeX）和 `build/main.log`（LaTeX）。确认没有其他任务在编译后，可依次执行 `:VimtexStop`、`:VimtexCompile -g` 强制重编一次并继续监听。请把 `main` 换成自己的主文件名。

### 如何选择引擎

状态栏文件名旁显示当前论文的引擎。打开或保存文档时，按照以下优先级选择。

1. 主文件开头的引擎指令优先。可选 `% !TeX program = pdflatex`、`% !TeX program = xelatex` 或 `% !TeX program = lualatex`，只写一条。
2. 没有指令时，VimTeX 检查 `latexmkrc` 中的 `$pdf_mode`。
3. 都未指定时，扫描主文件及 VimTeX 识别到的章节。非注释内容出现汉字，或使用 `ctex` 文档类、`ctex`、`xeCJK`、`fontspec`、`unicode-math` 宏包或 `\setCJK…` 命令时使用 XeLaTeX。其他情况默认 pdfLaTeX。

仅有中文注释或仅加载 `CJKutf8` 不会触发切换。投稿模板如果指定了引擎，建议在主文件中明确写出。切换引擎可能改变字体和断行，行距由论文模板、字体和排版命令共同决定。

## 安装与恢复

### Windows 一键安装

适用于 Windows 10/11 x64，需要可联网的 PowerShell 5.1、系统自带的 `curl.exe`、`tar.exe` 和 .NET Framework 4.x。请用平时写论文的 Windows 账户运行，选择自己可写的本地目录。

1. 下载 [main 分支的 ZIP](https://github.com/SivanLaai/nvimrc/archive/refs/heads/main.zip)，完整解压。已有完整配置包可直接用。若仓库默认打开的是 `master`，请切换到 `main`。
2. 保存工作，关闭 Neovim、SumatraPDF 和 MSYS2 终端。双击 [install.cmd](install.cmd)，在提示处按回车使用 **`D:\Program Files`**，或输入 `E:\Apps`、`F:/Program Files` 等目录。路径含空格时不需要额外引号。没有 D 盘时请直接输入其他目录，脚本不会自动改用 C 盘。
3. 等待安装完成。从开始菜单打开 **Neovim (WezTerm)**，或者重新打开 WezTerm，在论文目录运行 `nvim main.tex`。按下文的[快速自测](#快速自测)验证编译和双向跳转。

如果 Windows 提示下载的脚本无法运行，请先核对文件来源和内容。确认可信后，可在 ZIP 的「属性」中解除锁定，再重新解压。脚本不会永久修改 PowerShell 执行策略。

也可以在解压后的目录打开 PowerShell。第一条命令只预览安装计划，第二条直接使用指定路径。省略 `-InstallDir` 和 `-WhatIf` 即可交互选择。

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\install.ps1 -WhatIf
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\install.ps1 -InstallDir "E:\Program Files"
```

### 安装 WezTerm 配置

完整安装会把 [wezterm.lua](wezterm/wezterm.lua) 和 [Catppuccin 配色](wezterm/lua/catppuccin.lua) 复制到 `%USERPROFILE%\.config\wezterm`。只需要装终端时，在解压后的项目目录里运行下面的命令，不会安装 Neovim、LaTeX 或 MSYS2。加上 `-WhatIf` 可以先预览。

```bat
install.cmd -WezTermOnly -InstallDir "E:\Program Files"
```

- **已有配置**　安装脚本会保留现有的 WezTerm 配置。需要手动合并时，请同时对照项目里的两个 Lua 文件。修改生效前可重新打开 WezTerm。
- **启动环境**　默认打开 MINGW64。配置从安装脚本加入 PATH 的 `nvimrc-cmd` 找到 MSYS2，也可以设置环境变量 `MSYS2_ROOT` 指定包含 `msys2_shell.cmd` 的目录。找不到时打开 CMD。直接在 CMD 中输入 `msys2` 仍进入 UCRT64。
- **标签页和窗口标题**　标签页显示序号、当前文件夹和程序名，例如 `1 · TCAD26 · nvim`。窗口标题显示 `TCAD26 · nvim`。切换分屏时，标题跟随当前窗格。Windows 下，Neovim 启动的语言服务和编译程序仍显示为 `nvim`。手动命名的标签保留原名，窗口标题会在自定义名称后加上程序名。
- **常用操作**　`Alt + L` 打开启动菜单，包含可用的 MSYS2、CMD、PowerShell 和本机 `~/.ssh/config` 的简单 Host 别名。`Alt + F9` 选择标签页，`Ctrl + Shift + H/J/K/L` 切换分屏，右键粘贴，`Ctrl + 单击` 打开链接。SSH 主机和密钥不会随配置分发。
- **外观**　启动时最大化，使用 Catppuccin Mocha 和 Hack Nerd Font。缺少字体时，脚本校验并解压 [Hack Nerd Font](https://github.com/ryanoasis/nerd-fonts/releases/tag/v3.5.1) 到所选安装目录的 `HackNerdFont` 下，通过[字体目录](https://wezterm.org/config/lua/config/font_dirs.html)供 WezTerm 使用。背景图可选，放在 `wezterm.lua` 旁并命名为 `wez1_bg.jpg` 即可。没有图片时使用主题底色。

### 在 CMD 和 MSYS2 Bash 里工作

完整安装会一并配置 MSYS2。已经装好 Neovim 时，在配置目录打开 CMD，执行下面的第二条命令即可单独配置 MSYS2 和 Windows Git。第一条只预览，不会写入文件。

```bat
install.cmd -Msys2Only -InstallDir "E:\Program Files" -WhatIf
install.cmd -Msys2Only -InstallDir "E:\Program Files"
```

- 脚本优先复用安装目录、PATH、开始菜单或常用位置中的 MSYS2。找不到时，从官方发布页下载经 SHA-256 校验的安装程序，安装到所选目录下的 `msys64`。如需指定安装位置，可加 `-Msys2Dir "D:\msys64"`。[MSYS2 官方安装指南](https://www.msys2.org/docs/installer/)建议新装时使用不含空格的较短路径。
- Windows 复用现有 Git，缺少时补装 MinGit。MSYS2 缺包时会用 pacman 更新并补装 Git、OpenSSH、Perl、Make、patch、rsync、zip、unzip、diffutils 和 Bash 补全。请先保存工作并关闭正在使用的 MSYS2 终端。默认下载源较慢时可加 `-Msys2ChinaMirror`，只在本次安装中使用随 MSYS2 提供的国内 HTTPS 镜像。要在完整安装中略过这一部分，可加 `-SkipMsys2`。
- **共用 SSH 目录**　MSYS2 的 `~/.ssh` 通过 [Windows 目录联接](https://learn.microsoft.com/zh-cn/windows/win32/fileio/hard-links-and-junctions) 指向 `%USERPROFILE%\.ssh`。修改或删除其中的文件会同时影响两边。已有独立目录时脚本会保留并提示处理。两边的 SSH 客户端和代理进程仍各自运行。
- **Git 提交身份**　MSYS2 未设置全局姓名和邮箱时，首次从 Windows 用户的 `.gitconfig` 复制这两项。其余 Git 配置各自管理，后续修改不会同步。
- **命令入口**　重开终端后，CMD 中输入 `msys2` 或 `bash`，在当前目录进入 UCRT64 Bash。用 `exit` 返回。若另有 WSL 或 Bash，优先使用 `msys2`。CMD 只加入 `msys64\nvimrc-cmd` 下的启动脚本，保留 Windows 自己的 Git、SSH 和 Perl。Bash 通过登录文件加载 `~/.config/nvimrc/windows-tools.sh`，使用 MSYS2 的 Git 和 SSH。用 `nvim` 或 `latexmk` 时会优先调用 Windows 版依赖。

在新开的 CMD 中做本地检查，第一行显示 CMD 的程序位置，最后一行在 Bash 里检查共享目录，全程无需连接 SSH 服务器。

```bat
where git ssh msys2
git --version
ssh -V
msys2 -c "git --version && ssh -V && test -d ~/.ssh && echo SSH-OK"
```

### 安装范围

- **软件**　[安装脚本](install.ps1) 先检查指定目录和 `PATH`，复用已有程序。缺少时会下载 MinGit、Neovim、[WezTerm](https://wezterm.org/install/windows.html)、[SumatraPDF 便携版](https://www.sumatrapdfreader.org/docs/SumatraPDF-portable)、ripgrep、fd 和 [Strawberry Perl](https://strawberryperl.com/)。程序下载包会先校验 SHA-256。新程序目录加入当前用户的 `PATH`。
- **LaTeX**　已有可用的 TeX Live 或 MiKTeX 时继续使用。新机器通过 [MiKTeX 官方部署工具](https://docs.miktex.org/manual/miktexsetup.html) 安装基础版，补装 `latexmk`、`ctex`、`xecjk`、`fontspec` 等包，并为新安装的 MiKTeX 启用按需补包。已有发行版缺少命令或中文宏包时，用其包管理器补齐。
- **配置与插件**　优先复制安装脚本同目录的完整配置。单独运行 `install.ps1` 时会通过 Git 拉取 `SivanLaai/nvimrc` 的 `main` 分支。全新安装时，配置和插件数据分别在安装根目录的 `nvimrc` 和 `nvim-data` 下。脚本在 `%LOCALAPPDATA%` 创建对应的目录联接，保留 Neovim 的标准入口。已有配置和数据不会搬迁。检测到其他 Neovim 配置时会停止，请先自行备份。
- **预览**　脚本编译反向搜索启动器，备份有改动的 SumatraPDF 设置文件，只更新双向跳转需要的两项。无需再手工执行下节命令。便携版的设置文件位于程序旁，安装版通常在 `%LOCALAPPDATA%\SumatraPDF`。
- **重试**　下载中断后在原目录重跑。安装根目录下的 `.nvimrc-setup` 缓存下载包和 MiKTeX 安装源。安装成功后可以删除这个缓存目录。已有程序、Windows 的用户设置、开始菜单快捷方式及系统临时文件仍可能位于系统盘。

### 手动检查或恢复

在新开的 PowerShell 中检查依赖。

```powershell
Get-Command git, nvim, wezterm, SumatraPDF.exe, perl, rg, fd, latexmk, pdflatex, xelatex, synctex
```

手动部署时，将完整配置放到 `%LOCALAPPDATA%\nvim`，确保 `init.lua` 就在该目录下。启动 Neovim 后执行 `:Lazy restore` 恢复 `lazy-lock.json` 锁定的版本。需要升级插件时再用 `:Lazy sync`，该命令也会清理未使用的插件并更新锁文件。

运行 `:Mason` 检查 Texlab 和 Tree-sitter CLI，缺少时执行 `:MasonInstall texlab tree-sitter-cli`。用 `:checkhealth vimtex` 检查编译和预览环境。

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

- **Gitsigns 报 `ENOENT ... 'git'`**　安装或更换 Git 后，旧终端可能仍沿用旧的 PATH。Neovim 在 Windows 上找不到 Git 时会从系统和用户 PATH 重新查找，只给当前编辑器补上 Git 目录。运行 `:echo exepath('git')` 检查。若结果为空，请在新开的 CMD 里运行 `where git`。若 CMD 也找不到，可运行 `install.cmd -Msys2Only` 补装 Git 和 MSYS2 工具。完全退出并重新打开 WezTerm 可让各终端继承最新的 PATH。

- **保存后 PDF 没更新**　先看 `:VimtexStatus`，停止时按 `,lc`。有错误时用 `:VimtexErrors` 查看第一条错误，再检查 `build/main.log`。
- **双击源码没有跳转**　检查 `:set filetype?` 是否为 `tex`、`:set mouse?` 是否包含 `a`，再用 `:verbose nmap <2-LeftMouse>` 查看映射。试运行 `:VimtexView` 可区分鼠标问题和预览问题。
- **PDF 跳不回源码**　确认打开了本次编译的 PDF，且旁边有对应的 SyncTeX 文件。检查上面生成的两个绝对路径、启动器和 Lua 脚本，再确认论文仍在 Neovim 里打开。
- **已定位但窗口未切回**　从 WezTerm 内启动 Neovim，确认 `wezterm.exe` 在 `PATH` 中。定位时如果主动切到了其他应用，启动器会停止请求焦点。
- **项目列表为空或搜索报错**　先打开带有项目标记的文件，确认 `:pwd`，再检查 `:echo executable('rg')` 和 `:echo executable('fd')` 是否都返回 `1`。

## 配置文件

| 文件 | 修改内容 |
| --- | --- |
| [install.cmd](install.cmd) 和 [install.ps1](install.ps1) | Windows 安装入口、MSYS2、CMD 与 Bash 工具配置 |
| [wezterm/wezterm.lua](wezterm/wezterm.lua) 和 [配色文件](wezterm/lua/catppuccin.lua) | 终端外观、快捷键、默认 Shell 和启动菜单 |
| [init.lua](init.lua) 和 [lua/mappings.lua](lua/mappings.lua) | 前缀键和自定义快捷键 |
| [lua/plugins/init.lua](lua/plugins/init.lua) 和 [lua/plugins/telescope.lua](lua/plugins/telescope.lua) | 插件、会话、项目识别规则 |
| [lua/configs/vimtex.lua](lua/configs/vimtex.lua) | 持续编译、输出目录、预览和目录窗口 |
| [lua/configs/tex_engine.lua](lua/configs/tex_engine.lua) 和 [lua/configs/tex_statusline.lua](lua/configs/tex_statusline.lua) | 编译引擎判断和状态栏显示 |
| [lua/configs/tex_watch.lua](lua/configs/tex_watch.lua) 和 [lua/configs/latexmk_win.lua](lua/configs/latexmk_win.lua) | Windows 路径识别、重复编译检查与进程清理 |
| [lua/configs/lspconfig.lua](lua/configs/lspconfig.lua) 和 [lua/configs/texmagic.lua](lua/configs/texmagic.lua) | Texlab 的构建与预览参数 |
| [after/ftplugin/tex.lua](after/ftplugin/tex.lua) | 仅对 LaTeX 文件生效的鼠标跳转 |
