#Requires -Version 5.1
<#
.SYNOPSIS
  在 Windows x64 上安装写 LaTeX 所需的工具及 SivanLaai/nvimrc。
.EXAMPLE
  .\install.ps1
.EXAMPLE
  .\install.ps1 -InstallDir 'E:\Tools' -WhatIf
.EXAMPLE
  .\install.ps1 -Msys2Only -InstallDir 'E:\Program Files' -Msys2ChinaMirror
.EXAMPLE
  .\install.ps1 -WezTermOnly -InstallDir 'E:\Program Files'
#>
[CmdletBinding()]
param(
    [string]$InstallDir,
    [string]$Msys2Dir,
    [switch]$Msys2Only,
    [switch]$WezTermOnly,
    [switch]$SkipMsys2,
    [switch]$Msys2ChinaMirror,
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

function Get-VerifiedDownload($Package) {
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
    return $zip
}

function Get-PackageDirectory($Package) {
    $zip = Get-VerifiedDownload $Package
    $temp = Join-Path ([IO.Path]::GetDirectoryName($zip)) ([guid]::NewGuid().ToString('N'))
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

# Only distribute the two Lua files, never local pictures, fonts or host data.
$weztermFiles = @('lua\catppuccin.lua','wezterm.lua')

function Copy-WezTermConfig([string]$Source, [string]$Destination) {
    [IO.Directory]::CreateDirectory("$Destination\lua") | Out-Null
    foreach ($file in $weztermFiles) {
        [IO.File]::Copy("$Source\$file", "$Destination\$file", $false)
    }
}

function Install-WezTermFont([string]$Destination) {
    $available = & $apps.WezTerm --skip-config ls-fonts --list-system
    if ($LASTEXITCODE -eq 0 -and ($available -match '"Hack Nerd Font"')) { return }
    # Keep this font local to WezTerm. No administrator rights or registry edits.
    $font = @{
        Name = 'HackNerdFont'; Bin = 'HackNerdFont-Regular.ttf'
        Url = 'https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/Hack.zip'
        Hash = 'fa24da7de7cefe7766614d27762570b20453c852fc1d5b657111666df9a5e449'
    }
    $folder = Join-Path $root $font.Name
    if (![IO.File]::Exists("$folder\$($font.Bin)")) {
        Install-PortablePackage $font $folder
    }
    New-Item -ItemType Junction -Path "$Destination\fonts" -Target $folder | Out-Null
}

function Install-WezTermConfig {
    $destination = Join-Path $env:USERPROFILE '.config\wezterm'
    $exeDir = [IO.Path]::GetDirectoryName($apps.WezTerm)
    $other = @("$exeDir\wezterm.lua", "$env:USERPROFILE\.wezterm.lua", "$destination\wezterm.lua",
        "$destination\lua\catppuccin.lua")
    if ($env:XDG_CONFIG_HOME) { $other += "$env:XDG_CONFIG_HOME\wezterm\wezterm.lua" }
    if ($env:WEZTERM_CONFIG_FILE -or ($other | Where-Object { Test-Path -LiteralPath $_ })) {
        Write-Host '保留已有 WezTerm 配置，不覆盖个人设置。'
        return
    }
    Write-Host "配置 WezTerm  $destination  (Catppuccin Mocha / Hack Nerd Font)"
    if ($WhatIf) { return }
    # The standalone installer may have cloned nvimrc into the config directory.
    $source = "$PSScriptRoot\wezterm"
    if (![IO.File]::Exists("$source\wezterm.lua")) { $source = "$config\wezterm" }
    foreach ($file in $weztermFiles) {
        if (![IO.File]::Exists("$source\$file")) {
            throw "缺少 wezterm\$file。请完整解压配置包后运行 install.cmd -WezTermOnly。"
        }
    }
    [IO.Directory]::CreateDirectory($destination) | Out-Null
    if (!(Test-Path -LiteralPath "$destination\fonts")) {
        Install-WezTermFont $destination
    }
    Copy-WezTermConfig $source $destination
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
                if ([IO.File]::Exists("$PSScriptRoot\wezterm\wezterm.lua")) {
                    Copy-WezTermConfig "$PSScriptRoot\wezterm" "$target\wezterm"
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

function Test-MsysRoot([string]$Dir) {
    return [IO.File]::Exists("$Dir\msys2_shell.cmd") -and [IO.File]::Exists("$Dir\usr\bin\pacman.exe") -and
        [IO.File]::Exists("$Dir\usr\bin\bash.exe")
}

function Resolve-MsysRoot {
    if ($Msys2Dir) { return Resolve-InstallDirectory $Msys2Dir }
    $preferred = Join-Path $root 'msys64'
    if (Test-MsysRoot $preferred) { return $preferred }
    $launcher = Find-Application 'msys2_shell.cmd'
    if ($launcher -and (Test-MsysRoot (Split-Path $launcher))) { return Split-Path $launcher }
    # The official installer registers shortcuts even when MSYS2 is not on PATH.
    foreach ($folder in 'Programs','CommonPrograms') {
        $link = Join-Path ([Environment]::GetFolderPath($folder)) 'MSYS2\MSYS2 UCRT64.lnk'
        if ([IO.File]::Exists($link)) {
            $target = (New-Object -ComObject WScript.Shell).CreateShortcut($link).TargetPath
            if ($target -and (Test-MsysRoot (Split-Path $target))) { return Split-Path $target }
        }
    }
    foreach ($drive in [IO.DriveInfo]::GetDrives()) {
        if ($drive.DriveType -ne 'Fixed' -or -not $drive.IsReady) { continue }
        foreach ($relative in 'msys64','Program Files\msys64') {
            $candidate = Join-Path $drive.Name $relative
            if (Test-MsysRoot $candidate) { return $candidate }
        }
    }
    return $preferred
}

function Install-MsysPackages([string]$Dir) {
    $pacman = "$Dir\usr\bin\pacman.exe"
    $packages = @('git','openssh','perl','make','patch','rsync','zip','unzip','diffutils','bash-completion')
    $installed = @(& $pacman -Qq)
    if ($LASTEXITCODE) { throw '无法读取 MSYS2 包数据库。' }
    if (-not ($packages | Where-Object { $_ -notin $installed })) {
        Write-Host 'MSYS2 软件包已就绪。'
        return
    }
    # A core upgrade can terminate MSYS2 terminals. Never close a user's shell.
    $open = Get-Process -Name bash,sh,mintty,pacman -ErrorAction SilentlyContinue |
        Where-Object { $_.Path -like "$Dir\usr\bin\*" }
    if ($open -or [IO.File]::Exists("$Dir\var\lib\pacman\db.lck")) {
        throw "MSYS2 正在使用。请保存工作并关闭该环境的终端后，在 CMD 中重试。"
    }
    $oldPath = $env:Path
    $oldSystem = $env:MSYSTEM
    $temporary = $null
    try {
        $env:Path = "$Dir\usr\bin;$env:SystemRoot\System32;$env:SystemRoot"
        $env:MSYSTEM = 'MSYS'
        $opts = @('--noconfirm')
        if ($Msys2ChinaMirror) {
            # Select HTTPS mirrors already distributed by MSYS2 for this run only.
            $conf = [IO.File]::ReadAllText("$Dir\etc\pacman.conf")
            foreach ($repo in 'msys','mingw') {
                $include = "Include = /etc/pacman.d/mirrorlist.$repo"
                $lines = @(Get-Content -LiteralPath "$Dir\etc\pacman.d\mirrorlist.$repo" |
                    Where-Object { $_ -match '^Server = https://mirrors\.(bfsu|ustc|tuna\.tsinghua)\.edu\.cn/msys2/' })
                if (!$lines -or !$conf.Contains($include)) { throw '未找到对应镜像，请去掉 -Msys2ChinaMirror 后重试。' }
                $conf = $conf.Replace($include, ($lines -join [char]10))
            }
            $leaf = 'nvimrc-' + [guid]::NewGuid().ToString('N') + '.conf'
            $temporary = Join-Path "$Dir\tmp" $leaf
            [IO.File]::WriteAllText($temporary, $conf, $utf8)
            $opts += '--config',"/tmp/$leaf"
        }
        # A second invocation finishes the upgrade after any runtime update.
        Invoke-Tool $pacman ($opts + '-Syu')
        Invoke-Tool $pacman ($opts + @('-Su','--needed') + $packages)
        Invoke-Tool $pacman (@('-Q') + $packages)
    } finally {
        $env:Path = $oldPath
        $env:MSYSTEM = $oldSystem
        if ($temporary -and [IO.File]::Exists($temporary)) { Remove-Item -LiteralPath $temporary }
    }
}

function Connect-MsysSsh([string]$HomeDir) {
    $windowsSsh = Join-Path $env:USERPROFILE '.ssh'
    $shared = Join-Path $HomeDir '.ssh'
    if ($shared -eq $windowsSsh) { return }
    $existing = Get-ChildItem -LiteralPath $HomeDir -Force | Where-Object Name -eq '.ssh'
    if ($existing) {
        if ($existing.LinkType -in 'Junction','SymbolicLink' -and
            [string]$existing.Target -eq $windowsSsh -and (Test-Path -LiteralPath $shared -PathType Container)) {
            Write-Host "已共享  $shared -> $windowsSsh"
            return
        }
        throw "已保留 MSYS2 中原有的 $shared。请先确认并自行合并，再移走该目录或旧链接后重试。"
    }
    if (-not [IO.Directory]::Exists($windowsSsh)) {
        [IO.Directory]::CreateDirectory($windowsSsh) | Out-Null
    }
    New-Item -ItemType Junction -Path $shared -Target $windowsSsh -ErrorAction Stop | Out-Null
    Write-Host "已联接  $shared -> $windowsSsh"
}

function Write-SetupFile([string]$File, [string]$Content) {
    if (Test-Path -LiteralPath $File) {
        $item = Get-Item -Force -LiteralPath $File
        if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "已保留已有目录或链接 $File"
        }
        $old = [IO.File]::ReadAllText($File)
        if ($old -ceq $Content) { return }
        if (!$old.StartsWith('# nvimrc managed') -and !$old.StartsWith('@rem nvimrc managed')) {
            throw "已有同名文件，未覆盖 $File"
        }
    }
    [IO.File]::WriteAllText($File, $Content, $utf8)
}

function Install-MsysCommands([string]$Dir) {
    # Only put launchers on the user PATH. Windows Git, OpenSSH and Perl keep
    # their own DLLs and the shell's PATH changes are local to each command.
    $bin = Join-Path $Dir 'nvimrc-cmd'
    [IO.Directory]::CreateDirectory($bin) | Out-Null
    $preamble = @('@rem nvimrc managed','@echo off','setlocal DisableDelayedExpansion')
    $commands = @('msys2','bash','pacman','make','patch','rsync','zip','unzip','diff')
    foreach ($name in 'ssh','scp','sftp','ssh-keygen','perl') {
        if (!(Find-Application "$name.exe")) { $commands += $name }
    }
    foreach ($name in $commands) {
        $lines = $preamble
        if ($name -in 'msys2','bash') {
            $lines += 'set "MSYSTEM=UCRT64"','set "CHERE_INVOKING=1"','"%~dp0..\usr\bin\bash.exe" --login %*'
        } else {
            $lines += 'set "PATH=%~dp0..\usr\bin;%PATH%"'
            $lines += '"%~dp0..\usr\bin\' + $name + '.exe" %*'
        }
        $lines += 'exit /b %errorlevel%',''
        Write-SetupFile "$bin\$name.cmd" ($lines -join [Environment]::NewLine)
    }
    $script:paths += $bin
}

function Set-MsysBashPath([string]$Dir, [string]$HomeDir) {
    # Restrict the import to installed Windows tools, without inheriting a
    # transient terminal/agent PATH or overriding /usr/bin/git and /usr/bin/ssh.
    $oldPath = $env:Path
    try {
        $env:Path = ($paths + @([Environment]::ExpandEnvironmentVariables(
            [Environment]::GetEnvironmentVariable('Path','Machine') + ';' +
            [Environment]::GetEnvironmentVariable('Path','User')))) -join ';'
        $dirs = foreach ($tool in 'nvim','rg','fd','latexmk','pdflatex','xelatex','synctex','SumatraPDF','wezterm','gh','perl','git','ssh') {
            $exe = Find-Application "$tool.exe"
            if ($exe) { [IO.Path]::GetDirectoryName($exe) }
        }
    } finally { $env:Path = $oldPath }
    if (!$dirs) { return }
    $joined = ($dirs | Select-Object -Unique) -join ';'
    $unix = & "$Dir\usr\bin\cygpath.exe" -up $joined
    if ($LASTEXITCODE -or !$unix -or $unix -match "[\r\n]") { throw '无法转换 Windows 工具路径。' }
    $quoted = "'" + $unix.Replace("'", "'\''") + "'"
    $configDir = Join-Path $HomeDir '.config\nvimrc'
    [IO.Directory]::CreateDirectory($configDir) | Out-Null
    # Keep Bash on MSYS2 tools. Only Windows Neovim and MiKTeX should
    # prefer native Git, OpenSSH and Strawberry Perl in their children.
    $script = @(
        '# nvimrc managed'
        ('_nvimrc_win=' + $quoted)
        'case ":$PATH:" in *":$_nvimrc_win:"*) ;; *) export PATH="$PATH:$_nvimrc_win" ;; esac'
        'if command -v nvim.exe >/dev/null && ! declare -F nvim >/dev/null; then'
        '  nvim() { HOME="$(cygpath -u "$USERPROFILE")" PATH="$_nvimrc_win:$PATH" command nvim.exe "$@"; }'
        'fi'
        'if command -v latexmk.exe >/dev/null && ! declare -F latexmk >/dev/null; then'
        '  latexmk() { PATH="$_nvimrc_win:$PATH" command latexmk.exe "$@"; }'
        'fi'
        ''
    ) -join [char]10
    Write-SetupFile "$configDir\windows-tools.sh" $script
    # Use the profile Bash already reads. Creating .bash_profile when only
    # .profile exists would silently disable the user's existing startup file.
    $profileFile = "$HomeDir\.bash_profile"
    foreach ($file in '.bash_profile','.bash_login','.profile') {
        if ([IO.File]::Exists("$HomeDir\$file")) { $profileFile = "$HomeDir\$file"; break }
    }
    $include = '[ ! -r "$HOME/.config/nvimrc/windows-tools.sh" ] || . "$HOME/.config/nvimrc/windows-tools.sh"'
    if (![IO.File]::Exists($profileFile) -or ![IO.File]::ReadAllText($profileFile).Contains($include)) {
        [IO.File]::AppendAllText($profileFile, ([char]10 + $include + [char]10), $utf8)
    }
}

function Set-MsysGitIdentity([string]$Dir) {
    # Keep other Git settings (particularly credential helpers) independent.
    # The two fields stay local, in the user's own Git configuration.
    $copyIdentity = @'
set -e
win="$(cygpath -u "$USERPROFILE")/.gitconfig"
if [[ -r "$win" && ! "$win" -ef ~/.gitconfig ]] &&
   ! git config --global --get user.name >/dev/null &&
   ! git config --global --get user.email >/dev/null &&
   name=$(git config --file "$win" --get user.name) &&
   email=$(git config --file "$win" --get user.email) &&
   [[ -n "$name" && -n "$email" ]]; then
    git config --global user.name "$name"
    git config --global user.email "$email"
    echo 'MSYS2 Git identity initialized from Windows.'
fi
# end
'@
    $copyIdentity.Replace([string][char]13, '') | & "$Dir\usr\bin\bash.exe" --login -s
    if ($LASTEXITCODE) { throw 'MSYS2 Git 提交身份初始化失败。' }
}

function Install-MsysEnvironment {
    $dir = Resolve-MsysRoot
    $found = Test-MsysRoot $dir
    if ($found) {
        Write-Host "复用 MSYS2  $dir"
    } else {
        if (Test-Path -LiteralPath $dir) { throw "此目录已存在，但不是完整的 MSYS2 安装，已保留 $dir。" }
        Write-Host "安装 MSYS2  $dir"
    }
    if ($WhatIf) {
        Write-Host '检查 MSYS2 Git、OpenSSH、Perl、Make、rsync 等，配置 CMD 和 Bash，共用 Windows .ssh。'
        return
    }
    if (!$found) {
        $installer = Get-VerifiedDownload @{
            Name = 'MSYS2'
            Url = 'https://github.com/msys2/msys2-installer/releases/download/2026-12-16/msys2-x86_64-20261216.exe'
            Hash = '1d2718a8800fc9d4c8a366118d45ff522d642021b41b47874cdd62fe436886e1'
        }
        $arguments = 'in --confirm-command --accept-messages --root "' + $dir.Replace('\','/') + '"'
        $proc = Start-Process -FilePath $installer -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
        if ($proc.ExitCode -ne 0 -or !(Test-MsysRoot $dir)) { throw "MSYS2 安装未完成，退出码 $($proc.ExitCode)。" }
    }
    $login = @(& "$dir\usr\bin\bash.exe" --login -c 'cygpath -wa ~')
    if ($LASTEXITCODE -or !$login -or ![IO.Directory]::Exists($login[-1])) { throw '无法确认 MSYS2 用户目录。' }
    $homeDir = $login[-1]
    Install-MsysPackages $dir
    Connect-MsysSsh $homeDir
    Set-MsysGitIdentity $dir
    Install-MsysCommands $dir
    Set-MsysBashPath $dir $homeDir
    Write-Host 'MSYS2 配置完成。新开 CMD 后运行 msys2 进入 UCRT64 Bash。'
}

if ($Msys2Only -and $WezTermOnly) { throw '-Msys2Only 与 -WezTermOnly 不能一起使用。' }
$fullInstall = !$Msys2Only -and !$WezTermOnly
if ($Msys2Only -and $SkipMsys2) { throw '-Msys2Only 与 -SkipMsys2 不能一起使用。' }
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
if ($fullInstall -and (Test-Path -LiteralPath $config) -and -not (Test-NvimConfig $config)) {
    throw "检测到其他 Neovim 配置。请先备份并移走 $config，脚本不会覆盖。"
}
$tools = @("$env:SystemRoot\System32\curl.exe","$env:SystemRoot\System32\tar.exe")
if ($fullInstall) { $tools += $csc }
foreach ($tool in $tools) {
    if (-not (Test-Path -LiteralPath $tool -PathType Leaf)) { throw "缺少 Windows 组件 $tool。" }
}
if (-not $WhatIf) {
    if ($fullInstall -and (Get-Process -Name SumatraPDF -ErrorAction SilentlyContinue)) {
        throw '请先关闭 SumatraPDF 再运行脚本，避免阅读器退出时覆盖新设置。'
    }
    [IO.Directory]::CreateDirectory($root) | Out-Null
    if ($fullInstall) { Write-Host '安装期间请保持 SumatraPDF 和 Neovim 关闭。' }
}

foreach ($pkg in $packages) {
    if ($Msys2Only -and $pkg.Name -ne 'MinGit') { continue }
    if ($WezTermOnly -and $pkg.Name -ne 'WezTerm') { continue }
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

if (!$fullInstall) {
    if ($Msys2Only) { Install-MsysEnvironment }
    if ($WezTermOnly) { Install-WezTermConfig }
    if (!$WhatIf) { Add-UserPath $paths }
    return
}

$sumatraDir = [IO.Path]::GetDirectoryName($apps.SumatraPDF)
$settings = "$env:LOCALAPPDATA\SumatraPDF\SumatraPDF-settings.txt"
if ([IO.File]::Exists("$sumatraDir\SumatraPDF-settings.txt") -or
    ($sumatraDir -eq "$root\SumatraPDF" -and -not [IO.File]::Exists("$sumatraDir\libsumatrapdf.dll"))) {
    $settings = "$sumatraDir\SumatraPDF-settings.txt"
}
if ($WhatIf) {
    Install-TeX
    Install-WezTermConfig
    if (!$SkipMsys2) { Install-MsysEnvironment }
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
Install-WezTermConfig
if (!$SkipMsys2) { Install-MsysEnvironment }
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
