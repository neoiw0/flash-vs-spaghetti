#requires -Version 7.0
<#
.SYNOPSIS
  把项目层治理模板初始化到指定仓库根目录。

.DESCRIPTION
  - 复制 templates/project/ 的内容到目标目录；
  - 自动把 {{PROJECT_NAME}} 替换成目标目录名（或 -Name 指定）；
  - 其余尖括号占位（如 `<模块>`）保留并提示，需要你按项目实际填写；
  - 已存在的文件默认不覆盖（加 -Force 覆盖）。

.EXAMPLE
  pwsh -NoProfile -File init-project.ps1 -Path D:\code\my-repo
  pwsh -NoProfile -File init-project.ps1 -Path . -Name "订单服务" -DryRun
#>
param(
    [string]$Path = '.',
    [string]$Name = '',
    [switch]$Force,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$PackRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$Src = Join-Path $PackRoot 'templates/project'

function Test-IsReparsePoint([string]$path) {
    $item = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
    if (-not $item) { return $false }
    return (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0)
}

if (-not (Test-Path $Src)) {
    Write-Host "[FAIL] 找不到模板目录: $Src" -ForegroundColor Red
    exit 1
}

# 0. 包源完整性：防止被篡改的模板直接铺进用户仓库
$manifestPath = Join-Path $PackRoot 'MANIFEST-FILES.txt'
if (-not (Test-Path $manifestPath)) {
    Write-Host "[FAIL] 包源缺少 MANIFEST-FILES.txt，拒绝初始化：$manifestPath" -ForegroundColor Red
    exit 1
}
$bad = @()
$expectedFiles = @{}
foreach ($line in Get-Content -LiteralPath $manifestPath -Encoding utf8) {
    $line = $line.Trim()
    if (-not $line -or $line.StartsWith('#')) { continue }
    $parts = $line -split '\s+', 4
    if ($parts.Count -lt 4) { $bad += "清单行格式错误: $line"; continue }
    $expectedHash = $parts[0]
    $expectedBytes = [int64]$parts[2]
    $rel = $parts[3] -replace '\\', '/'
    $expectedFiles[$rel] = $true
    $full = Join-Path $PackRoot $rel
    if (-not (Test-Path -LiteralPath $full)) { $bad += "缺少文件: $rel"; continue }
    if ((Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash -ne $expectedHash) {
        $bad += "hash 不匹配: $rel"
    }
    elseif ((Get-Item -LiteralPath $full).Length -ne $expectedBytes) {
        $bad += "字节数不匹配: $rel"
    }
}
foreach ($f in Get-ChildItem -LiteralPath $PackRoot -Recurse -File -Force) {
    $rel = $f.FullName.Substring($PackRoot.Length).TrimStart('\', '/') -replace '\\', '/'
    if ($rel -eq 'MANIFEST-FILES.txt' -or $rel -like '.git/*') { continue }
    if (-not $expectedFiles.ContainsKey($rel)) { $bad += "未登记文件: $rel" }
}
if ($bad.Count) {
    Write-Host ("[FAIL] 包源清单校验失败（{0} 项）：{1}" -f $bad.Count, ($bad -join '; ')) -ForegroundColor Red
    exit 1
}
Write-Host "包源清单校验通过（$($expectedFiles.Count) 个文件）" -ForegroundColor DarkGray

if (-not (Test-Path -PathType Container $Path)) {
    Write-Host "[FAIL] 目标目录不存在或不是目录: $Path" -ForegroundColor Red
    exit 1
}
$dest = [System.IO.Path]::GetFullPath((Resolve-Path $Path).Path)
$packFull = [System.IO.Path]::GetFullPath((Resolve-Path $PackRoot).Path)
$packPrefix = $packFull.TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar
if ($dest -eq $packFull -or $dest.StartsWith($packPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
    Write-Host "[FAIL] 目标不能是治理包自身或其子目录: $dest" -ForegroundColor Red
    exit 1
}
if (Test-IsReparsePoint $dest) {
    Write-Host "[FAIL] 目标目录含符号链接/联接点，拒绝初始化: $dest" -ForegroundColor Red
    exit 1
}
if (-not $Name) { $Name = Split-Path -Leaf $dest }

Write-Host "项目治理初始化" -ForegroundColor Cyan
Write-Host "  模板 : $Src"
Write-Host "  目标 : $dest"
Write-Host "  名称 : $Name"
if ($DryRun) { Write-Host '  模式 : 试运行' -ForegroundColor Yellow }
Write-Host ''

$copied = @(); $skipped = @(); $backedUp = @()
foreach ($item in Get-ChildItem $Src -Recurse -File) {
    $rel = $item.FullName.Substring($Src.Length).TrimStart('\', '/')
    $target = Join-Path $dest $rel
    if ((Test-Path $target) -and -not $Force) { $skipped += $rel; continue }
    $dir = Split-Path $target -Parent
    if ((Test-Path $target) -and (Test-IsReparsePoint $target)) {
        throw "检测到目标文件是符号链接/联接点，拒绝覆盖：$target"
    }
    if ((Test-Path $dir) -and (Test-IsReparsePoint $dir)) {
        throw "检测到目标目录是符号链接/联接点，拒绝写入：$dir"
    }
    if ($DryRun) { Write-Host "  [dry] $rel" }
    else {
        if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        if ((Test-Path $target) -and $Force) {
            Copy-Item -LiteralPath $target -Destination "$target.bak-$stamp" -Force
            $backedUp += $rel
        }
        Copy-Item $item.FullName $target -Force
    }
    $copied += $rel
}

# 替换占位符
if (-not $DryRun) {
    $mdFiles = Get-ChildItem $dest -Recurse -File -Include '*.md' | Where-Object { $copied -contains $_.FullName.Substring($dest.Length).TrimStart('\', '/') }
    foreach ($f in $mdFiles) {
        $t = [System.IO.File]::ReadAllText($f.FullName, [System.Text.UTF8Encoding]::new($false))
        if ($t.Contains('{{PROJECT_NAME}}')) {
            [System.IO.File]::WriteAllText($f.FullName, $t.Replace('{{PROJECT_NAME}}', $Name), [System.Text.UTF8Encoding]::new($false))
        }
    }
}

Write-Host ''
Write-Host "已复制 $($copied.Count) 个文件；跳过已存在 $($skipped.Count) 个；备份被覆盖文件 $($backedUp.Count) 个" -ForegroundColor Green
if ($backedUp.Count) { Write-Host "  被覆盖文件的备份：<原文件>.bak-$stamp" -ForegroundColor Cyan }
Write-Host '（不用一次读完：首周只读 AGENTS.md、PROJECT-LEDGER.md、LOCAL-ENVIRONMENT.md，其余按「读取时机」按需打开）' -ForegroundColor Yellow
if ($skipped.Count) { $skipped | ForEach-Object { Write-Host "  跳过: $_" -ForegroundColor DarkGray } }
Write-Host ''
Write-Host '接下来（必做三件事）：' -ForegroundColor Cyan
Write-Host '  1. 打开 AGENTS.md：删掉「读取边界」表里本项目不存在的文件行'
Write-Host '  2. 打开 LOCAL-ENVIRONMENT.md：填真实路径、工具、版本'
Write-Host '  3. 跑一次：pwsh -NoProfile -File tools/verify-governance.ps1'
Write-Host ''
Write-Host '可选：按 docs/ONBOARDING-20MIN.md 第 4 步手动启用 Git hook；本脚本只复制 hook 文件，不会自动写 .git/hooks。' -ForegroundColor Yellow
Write-Host '注意：AGENTS.md 与 docs/design/ 里若出现 `<模块>` 这类尖括号占位，按项目实际模块名替换。' -ForegroundColor Yellow
Write-Host '提醒：全局层每台机器只需装一次；项目层是每个仓库各装一次。本脚本只处理 -Path 指定的这一个目录，其他项目请分别再运行一次。' -ForegroundColor Cyan
