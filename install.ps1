#Requires -Version 5.1
<#
.SYNOPSIS
  在 Windows x64 上安装写 LaTeX 所需的工具及 SivanLaai/nvimrc。
.EXAMPLE
  .\install.ps1
.EXAMPLE
  .\install.ps1 -InstallDir 'E:\Tools' -WhatIf
#>
[CmdletBinding()]
param(
    [string]$InstallDir,
    [switch]$WhatIf
)

$ErrorActionPreference = 'Stop'
$repository = 'https://github.com/SivanLaai/nvimrc.git'
$defaultDir = 'D:\Program Files'
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Resolve-InstallDirectory([string]$InputPath) {
    $path = $InputPath.Trim().Trim('"').Trim("'").Replace('/', '\')
    if ($path -notmatch '^[A-Za-z]:\\' -or $path.Substring(2) -match '[<>:"|?*;%]' -or
        $path -match '(^|\\)[^\\]*[. ](\\|$)') {
        throw '请输入完整的本地目录，例如 E:\Apps。路径不能包含分号、百分号或相对路径。'
    }
    $path = [IO.Path]::GetFullPath($path).TrimEnd('\')
    if ($path.Length -lt 4) { throw '请选择盘符下的一个文件夹。' }
    if (-not [IO.Directory]::Exists([IO.Path]::GetPathRoot($path))) {
        throw "找不到驱动器 $($path.Substring(0,2))，请指定其他安装目录。"
    }
    if ([IO.File]::Exists($path)) { throw "该路径是文件，无法用作安装目录。$path" }
    return $path
}

function Invoke-Tool([string]$Program, [string[]]$Arguments) {
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program 执行失败，退出码 $LASTEXITCODE。" }
}

function Find-Application([string]$Exe) {
    $app = Get-Command -Name $Exe -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($app) { return $app.Source }
}

# 固定官方 Windows x64 版本。升级时同时更新下载地址和 SHA-256。
$packages = @(
    @{
        Name = 'MinGit'; Bin = 'cmd\git.exe'
        Url = 'https://github.com/git-for-windows/git/releases/download/v2.56.1.windows.2/MinGit-2.56.1.2-64-bit.zip'
        Hash = 'e9a9cad9be796c049d2bf709aadb728d85615011675b8e0c67548bda66f30d28'
    }
    @{
        Name = 'Neovim'; Bin = 'bin\nvim.exe'
        Url = 'https://github.com/neovim/neovim/releases/download/v0.13.0/nvim-win64.zip'
        Hash = '9d740f043722c2c400d36d8ca3fd2e56b8b4438c2dc52e4070111a91194537b8'
    }
    @{
        Name = 'WezTerm'; Bin = 'wezterm.exe'
        Url = 'https://github.com/wezterm/wezterm/releases/download/20240203-110809-5046fc22/WezTerm-windows-20240203-110809-5046fc22.zip'
        Hash = '57e5d03b585303d81e8b8e96d1230362852eb39aca92b3b29c7a42cfb82f9ac4'
    }
    @{
        Name = 'SumatraPDF'; Bin = 'SumatraPDF.exe'
        Url = 'https://www.sumatrapdfreader.org/dl/rel/3.6.1/SumatraPDF-3.6.1-64.zip'
        Hash = '98b33a518d42986856d225064b0cd2d3643ecf78cbf84ab873d26cc51877a544'
    }
    @{
        Name = 'ripgrep'; Bin = 'rg.exe'
        Url = 'https://github.com/BurntSushi/ripgrep/releases/download/16.0.0/ripgrep-16.0.0-x86_64-pc-windows-msvc.zip'
        Hash = 'f418ae83e63046a94a7b5f3a44bf3a169f66e689164856ecee02547131c73931'
    }
    @{
        Name = 'fd'; Bin = 'fd.exe'
        Url = 'https://github.com/sharkdp/fd/releases/download/v10.5.2/fd-v10.5.2-x86_64-pc-windows-msvc.zip'
        Hash = '7edac75ef96b7e9a01ebb251a21ee86ea365a09adcfb865f1ec3346a906153b6'
    }
    @{
        Name = 'StrawberryPerl'; Bin = 'perl\bin\perl.exe'
        Url = 'https://github.com/StrawberryPerl/Perl-Dist-Strawberry/releases/download/SP_54232_64bit/strawberry-perl-5.42.3.2-64bit-portable.zip'
        Hash = '102f1c85d0b12e3e03931e07bf755a12d556726fac2f1a5f18f64f09f74f1cca'
    }
)
$texSetup = @{
    Name = 'MiKTeX'; Bin = 'miktexsetup_standalone.exe'
    Url = 'https://miktex.org/download/ctan/systems/win32/miktex/setup/windows-x64/miktexsetup-5.5.0+1763023-x64.zip'
    Hash = '0571e90f6d94353089b4f189fd82a532f9fe559a388c7e7f1102b14b3c1ae27d'
}

function Get-PackageDirectory($Package) {
    $cache = Join-Path $root '.nvimrc-setup'
    [IO.Directory]::CreateDirectory($cache) | Out-Null
    $zip = Join-Path $cache ([IO.Path]::GetFileName($Package.Url))
    if (-not (Test-Path -LiteralPath $zip -PathType Leaf) -or
        (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $Package.Hash) {
        Write-Host "下载 $($Package.Name)  $($Package.Url)"
        $partial = "$zip.part"
        $options = @('--fail','--location','--proto','=https','--proto-redir','=https',
            '--retry','3','--connect-timeout','30','--speed-limit','256','--speed-time','90',
            '--output',$partial,$Package.Url)
        $curl = "$env:SystemRoot\System32\curl.exe"
        if (Test-Path -LiteralPath $partial -PathType Leaf) {
            & $curl --continue-at - @options
            if ($LASTEXITCODE -in 22,33,36) { Invoke-Tool $curl $options }
            elseif ($LASTEXITCODE) { throw "续传失败，请稍后重试。$partial" }
        } else {
            Invoke-Tool $curl $options
        }
        if ((Get-FileHash -LiteralPath $partial -Algorithm SHA256).Hash -ne $Package.Hash) {
            Remove-Item -LiteralPath $partial
            throw "$($Package.Name) 下载文件的 SHA-256 与发布版本不符，已停止。"
        }
        Move-Item -LiteralPath $partial -Destination $zip -Force
    }
    $temp = Join-Path $cache ([guid]::NewGuid().ToString('N'))
    [IO.Directory]::CreateDirectory($temp) | Out-Null
    Invoke-Tool "$env:SystemRoot\System32\tar.exe" @('-xf',$zip,'-C',$temp)
    if ($Package.Name -eq 'SumatraPDF') {
        Rename-Item -LiteralPath "$temp\SumatraPDF-3.6.1-64.exe" -NewName 'SumatraPDF.exe'
    }
    # 部分压缩包在最外层多了一层带版本号的目录。
    if (Test-Path -LiteralPath "$temp\$($Package.Bin)" -PathType Leaf) { return $temp }
    $folders = @(Get-ChildItem -LiteralPath $temp -Directory | Where-Object {
        Test-Path -LiteralPath (Join-Path $_.FullName $Package.Bin) -PathType Leaf
    })
    if ($folders.Count -ne 1) { throw "压缩包中未找到唯一的 $($Package.Bin)。" }
    return $folders[0].FullName
}

function Install-PortablePackage($Package, [string]$Destination) {
    if (Test-Path -LiteralPath $Destination) { throw "已有同名目录，已保留原内容。$Destination" }
    $source = Get-PackageDirectory $Package
    # 只移动本次校验并解压的目录。目标必须是所选目录的直接子目录。
    $source = [IO.Path]::GetFullPath($source)
    if (-not $source.StartsWith("$root\.nvimrc-setup\", [StringComparison]::OrdinalIgnoreCase) -or
        [IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($Destination)) -ne $root) {
        throw '解压路径异常。'
    }
    [IO.Directory]::Move($source, $Destination)
}

function Install-TeX {
    $texRoot = Join-Path $root 'MiKTeX'
    $bin = Join-Path $texRoot 'miktex\bin\x64'
    $installed = Test-Path -LiteralPath "$bin\miktex.exe" -PathType Leaf
    $marker = Join-Path $root '.nvimrc-setup\tex-pending'
    if (-not $installed -and ((Find-Application 'pdflatex.exe') -or (Find-Application 'miktex.exe') -or
        (Find-Application 'xelatex.exe'))) {
        Write-Host '复用 PATH 中的 TeX 发行版。'
    } else {
        if (-not $installed) {
            Write-Host "安装 MiKTeX 到 $texRoot"
            if ($WhatIf) { return }
            if (Test-Path -LiteralPath $texRoot) { throw "已有同名目录，请检查 $texRoot。" }
            $setup = Join-Path (Get-PackageDirectory $texSetup) $texSetup.Bin
            $repo = Join-Path $root '.nvimrc-setup\tex-repository'
            [IO.Directory]::CreateDirectory($repo) | Out-Null
            $common = @('--verbose','--package-set=basic',"--local-package-repository=$repo")
            Invoke-Tool $setup ($common + 'download')
            [IO.File]::WriteAllText($marker, $texRoot, $utf8)
            Invoke-Tool $setup ($common + @(
                '--shared=no','--modify-path=no',"--user-install=$texRoot",
                "--user-config=$root\MiKTeX-config","--user-data=$root\MiKTeX-data",'install'
            ))
        }
        if ($WhatIf) { Write-Host "复用  $bin"; return }
        $script:paths += $bin
        $env:Path = "$bin;$env:Path"
        if ([IO.File]::Exists($marker)) {
            Invoke-Tool "$bin\initexmf.exe" @('--set-config-value=[MPM]AutoInstall=1')
            Invoke-Tool "$bin\miktex.exe" @('packages','update-package-database')
            Invoke-Tool "$bin\miktex.exe" @('packages','install','latexmk','xetex','ctex','xecjk','fontspec','chktex')
            Invoke-Tool "$bin\initexmf.exe" @('--update-fndb')
            Invoke-Tool "$bin\initexmf.exe" @('--mklinks')
        }
    }
    foreach ($cmd in 'latexmk','pdflatex','xelatex','synctex') {
        if (-not (Find-Application "$cmd.exe")) {
            throw "现有 TeX 环境缺少 $cmd。请在该发行版中补装或修正 PATH 后重试。"
        }
    }
    if (-not $WhatIf -and [IO.File]::Exists($marker) -and [IO.File]::Exists("$bin\miktex.exe")) {
        Remove-Item -LiteralPath $marker
    }
}

function Test-NvimConfig([string]$Dir) {
    foreach ($f in 'init.lua','lazy-lock.json','lua\configs\tex_engine.lua',
        'after\ftplugin\tex.lua','script\sumatra-inverse.cs','script\sumatra-inverse.lua') {
        if (-not [IO.File]::Exists((Join-Path $Dir $f))) { return $false }
    }
    return $true
}

function Install-NvimConfig {
    # 保留已有配置和数据。全新安装时，让 Neovim 的标准路径指向所选驱动器。
    $target = Join-Path $root 'nvimrc'
    if (-not (Test-Path -LiteralPath $config)) {
        if (-not (Test-Path -LiteralPath $target)) {
            if (Test-NvimConfig $PSScriptRoot) {
                Write-Host "从随附的配置安装到 $target"
                [IO.Directory]::CreateDirectory("$target\script") | Out-Null
                foreach ($item in 'init.lua','lazy-lock.json','lua','after','README.md','LICENSE',
                    'script\sumatra-inverse.cs','script\sumatra-inverse.lua','install.ps1','install.cmd') {
                    Copy-Item -LiteralPath "$PSScriptRoot\$item" -Destination "$target\$item" -Recurse
                }
            } else {
                Write-Host "从 $repository 下载 main 分支"
                Invoke-Tool $apps.MinGit @('clone','--single-branch','--branch','main',$repository,$target)
            }
        }
        if (-not (Test-NvimConfig $target)) { throw "配置不完整，请检查 $target。" }
        New-Item -Path $config -ItemType Junction -Target $target | Out-Null
    }
    if (-not (Test-Path -LiteralPath $data)) {
        $dataTarget = Join-Path $root 'nvim-data'
        [IO.Directory]::CreateDirectory($dataTarget) | Out-Null
        New-Item -Path $data -ItemType Junction -Target $dataTarget | Out-Null
    }
}

function Set-InverseSearch([string]$Settings, [string]$Helper, [string]$Editor) {
    $values = [ordered]@{
        EnableTeXEnhancements = 'true'
        InverseSearchCmdLine = '"{0}" "{1}" "%f" %l' -f $Helper, $Editor
    }
    $old = ''
    if ([IO.File]::Exists($Settings)) { $old = [IO.File]::ReadAllText($Settings) }
    $text = $old
    foreach ($key in $values.Keys) {
        $line = "$key = $($values[$key])"
        $pattern = "(?m)^$key[ \t]*=[^\r\n]*"
        if ($text -cmatch $pattern) {
            $text = [regex]::Replace($text, $pattern, $line.Replace('$','$$'))
        } else {
            $text = $line + [Environment]::NewLine + $text
        }
    }
    if ($text -ceq $old) { return }
    [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Settings)) | Out-Null
    if ([IO.File]::Exists($Settings)) {
        $backup = "$Settings.$(Get-Date -Format yyyyMMdd-HHmmss-fff).bak"
        Copy-Item -LiteralPath $Settings -Destination $backup
        Write-Host "已备份 $backup"
    }
    [IO.File]::WriteAllText($Settings, $text, $utf8)
}

function Add-UserPath([string[]]$Entries) {
    $current = [Environment]::GetEnvironmentVariable('Path','User')
    $existing = ($current + ';' + [Environment]::GetEnvironmentVariable('Path','Machine')).Split(';')
    $extra = @($Entries | Select-Object -Unique | Where-Object { $_ -and $_ -notin $existing })
    if ($extra.Count) {
        $newPath = ($extra + @($current) -join ';').TrimEnd(';')
        [Environment]::SetEnvironmentVariable('Path', $newPath, 'User')
    }
}

if (-not [Environment]::Is64BitOperatingSystem -or $env:OS -ne 'Windows_NT') {
    throw '需要 Windows x64 和 PowerShell 5.1 或更高版本。'
}
if ($InstallDir) {
    $root = Resolve-InstallDirectory $InstallDir
} elseif ($WhatIf) {
    $root = Resolve-InstallDirectory $defaultDir
} else {
    do {
        $answer = Read-Host "程序安装目录 [回车使用 $defaultDir]"
        if ([string]::IsNullOrWhiteSpace($answer)) { $answer = $defaultDir }
        try { $root = Resolve-InstallDirectory $answer }
        catch {
            if ([Console]::IsInputRedirected) { throw }
            Write-Warning $_
            $root = $null
        }
    } until ($root)
}

$config = Join-Path $env:LOCALAPPDATA 'nvim'
$data = Join-Path $env:LOCALAPPDATA 'nvim-data'
$csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
$paths = @()
$apps = @{}
Write-Host "程序安装目录  $root"
if ((Test-Path -LiteralPath $config) -and -not (Test-NvimConfig $config)) {
    throw "检测到其他 Neovim 配置。请先备份并移走 $config，脚本不会覆盖。"
}
foreach ($tool in $csc,"$env:SystemRoot\System32\curl.exe","$env:SystemRoot\System32\tar.exe") {
    if (-not (Test-Path -LiteralPath $tool -PathType Leaf)) { throw "缺少 Windows 组件 $tool。" }
}
if (-not $WhatIf) {
    if (Get-Process -Name SumatraPDF -ErrorAction SilentlyContinue) {
        throw '请先关闭 SumatraPDF 再运行脚本，避免阅读器退出时覆盖新设置。'
    }
    [IO.Directory]::CreateDirectory($root) | Out-Null
    Write-Host '安装期间请保持 SumatraPDF 和 Neovim 关闭。'
}

foreach ($pkg in $packages) {
    $dest = Join-Path $root $pkg.Name
    $exe = Join-Path $dest $pkg.Bin
    if (-not [IO.File]::Exists($exe)) {
        $found = Find-Application ([IO.Path]::GetFileName($exe))
        if ($found) { $exe = $found }
    }
    if ([IO.File]::Exists($exe)) {
        Write-Host "复用  $exe"
    } else {
        Write-Host "安装  $exe"
        if (-not $WhatIf) { Install-PortablePackage $pkg $dest }
    }
    $apps[$pkg.Name] = $exe
    if ($exe -eq (Join-Path $dest $pkg.Bin)) {
        $paths += [IO.Path]::GetDirectoryName($exe)
        if ($pkg.Name -eq 'StrawberryPerl') { $paths += "$dest\perl\site\bin","$dest\c\bin" }
    }
}

$sumatraDir = [IO.Path]::GetDirectoryName($apps.SumatraPDF)
$settings = "$env:LOCALAPPDATA\SumatraPDF\SumatraPDF-settings.txt"
if ([IO.File]::Exists("$sumatraDir\SumatraPDF-settings.txt") -or
    ($sumatraDir -eq "$root\SumatraPDF" -and -not [IO.File]::Exists("$sumatraDir\libsumatrapdf.dll"))) {
    $settings = "$sumatraDir\SumatraPDF-settings.txt"
}
if ($WhatIf) {
    Install-TeX
    if (Test-NvimConfig $config) { Write-Host "保留当前配置  $config" }
    elseif (Test-NvimConfig $PSScriptRoot) { Write-Host "使用随附配置  $PSScriptRoot" }
    else { Write-Host "克隆  $repository (main)" }
    Write-Host "恢复插件并安装 Texlab，设置反向搜索  $settings"
    Write-Host '预览结束，未下载或写入文件。'
    return
}

$env:Path = ($paths + @($env:Path)) -join ';'
Invoke-Tool $apps.Neovim @('--headless','-u','NONE','-i','NONE','-n',
    "+if !has('nvim-0.12') | echo 'Please update Neovim to 0.12+' | cquit | endif",'+qa')
Install-TeX
Install-NvimConfig
Add-UserPath $paths

# 不运行 Lazy sync，以免升级或清理用户已有的插件。
Write-Host '正在恢复锁定的 Neovim 插件，并检查 Texlab 和 Tree-sitter…'
Invoke-Tool $apps.Neovim @('--headless','-n','-i','NONE','+Lazy! restore','+qa')
$missing = @()
if (-not (Test-Path -LiteralPath "$data\mason\bin\texlab.cmd")) { $missing += 'texlab' }
if (-not (Test-Path -LiteralPath "$data\mason\bin\tree-sitter.cmd") -and
    -not (Find-Application 'tree-sitter.exe')) { $missing += 'tree-sitter-cli' }
if ($missing.Count) {
    $mason = '+MasonInstall ' + ($missing -join ' ')
    Invoke-Tool $apps.Neovim @('--headless','-n','-i','NONE',$mason,'+qa')
}
foreach ($item in 'lazy\vimtex','lazy\NvChad','lazy\telescope.nvim','mason\bin\texlab.cmd') {
    if (-not (Test-Path -LiteralPath "$data\$item")) { throw "缺少 $item，请检查网络后重新运行。" }
}

$helper = Join-Path $config 'script\sumatra-inverse.exe'
Invoke-Tool $csc @('/nologo','/target:winexe','/optimize+',"/out:$helper","$config\script\sumatra-inverse.cs")
Set-InverseSearch $settings $helper $apps.Neovim

$shortcutFile = Join-Path ([Environment]::GetFolderPath('Programs')) 'Neovim (WezTerm).lnk'
if (-not (Test-Path -LiteralPath $shortcutFile)) {
    $shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut($shortcutFile)
    $gui = Join-Path ([IO.Path]::GetDirectoryName($apps.WezTerm)) 'wezterm-gui.exe'
    if (-not (Test-Path -LiteralPath $gui)) { $gui = $apps.WezTerm }
    $shortcut.TargetPath = $gui
    $shortcut.Arguments = 'start -- "' + $apps.Neovim + '"'
    $shortcut.WorkingDirectory = $env:USERPROFILE
    $shortcut.Save()
}
Write-Host '安装完成。请从开始菜单打开 Neovim (WezTerm)，或重新打开终端运行 nvim main.tex。'
