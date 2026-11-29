#requires -Version 7.0
<#
.SYNOPSIS
  卸载 FLASH 攻占屎山（可回滚到安装前备份）。

.DESCRIPTION
  安全规则：
  - 安装时写入 .flash-vs-spaghetti-install.json，记录本包写入的每个文件和 SHA-256；
  - 卸载前先核对“当前对象是否仍与安装记录逐字节一致”；
  - 没有安装标记、或用户改过包内文件时，跳过并保留，避免误删用户自建的同名技能/策略；
  - -RestoreBackup 优先恢复安装前的同名目录/文件；安装前不存在则删除本包对象。

.EXAMPLE
  pwsh -NoProfile -File uninstall.ps1 -DryRun
  pwsh -NoProfile -File uninstall.ps1 -RestoreBackup
#>
param(
    [string]$Target = (Join-Path $env:USERPROFILE '.dsh'),
    [switch]$RestoreBackup,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$packSkills = @(
    'brainstorming', 'grill-gate', 'grilling', 'read-project-index', 'receiving-code-review',
    'record-requirement', 'systematic-debugging', 'task-breakdown', 'test-driven-development',
    'unattended-mode', 'verification-before-completion', 'write-docs-zh'
)

$Target = [System.IO.Path]::GetFullPath($Target)
$markerPath = Join-Path $Target '.flash-vs-spaghetti-install.json'
$script:Marker = $null
$script:HasMarker = $false
$script:UnsafeSkips = 0

if (Test-Path $markerPath) {
    try {
        $script:Marker = Get-Content -LiteralPath $markerPath -Raw -Encoding utf8 | ConvertFrom-Json
        $script:HasMarker = $true
    }
    catch {
        Write-Host "[WARN] 安装标记无法解析，按“无标记”处理：$markerPath" -ForegroundColor Yellow
    }
}

# 卸载对象以安装标记为准（兼容旧标记：从 files 的 skills/<name>/ 推导）
$managedSkills = @($packSkills)
if ($script:HasMarker -and $script:Marker.managedSkillDirs) {
    $managedSkills = @($script:Marker.managedSkillDirs | Where-Object { $_ -ne '_harness-policy' })
}
elseif ($script:HasMarker -and $script:Marker.files) {
    $derived = @()
    foreach ($prop in $script:Marker.files.PSObject.Properties) {
        if ($prop.Name -match '^skills/([^/]+)/') { $derived += $Matches[1] }
    }
    $managedSkills = @($derived | Where-Object { $_ -ne '_harness-policy' } | Select-Object -Unique)
}

# 技能根目录声明文件（LICENSE / THIRD-PARTY-NOTICES.md）也由 marker 管理。
$managedRootFiles = @()
if ($script:HasMarker -and $script:Marker.managedRootFiles) {
    $managedRootFiles = @($script:Marker.managedRootFiles | ForEach-Object {
        $r = [string]$_
        if ($r -like 'skills/*') { $r } else { "skills/$r" }
    })
}
elseif ($script:HasMarker -and $script:Marker.files) {
    $derived = @()
    foreach ($prop in $script:Marker.files.PSObject.Properties) {
        if ($prop.Name -match '^skills/[^/]+$') { $derived += $Matches[1] }
    }
    $managedRootFiles = @($derived | Select-Object -Unique)
}

function Get-TargetRelativePath([string]$path) {
    $full = [System.IO.Path]::GetFullPath($path)
    $root = $Target.TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar
    if (-not $full.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase)) { return $null }
    return ($full.Substring($root.Length) -replace '\\', '/')
}

function Resolve-TargetPath([string]$relative) {
    if ([string]::IsNullOrWhiteSpace($relative)) { return $null }
    if ([System.IO.Path]::IsPathRooted($relative)) {
        $full = [System.IO.Path]::GetFullPath($relative)
    }
    else {
        $full = [System.IO.Path]::GetFullPath((Join-Path $Target $relative))
    }
    $root = $Target.TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar
    if (-not $full.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase)) { return $null }
    return $full
}

function Test-ContainsReparsePoint([string]$path) {
    $item = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
    if (-not $item) { return $false }
    if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) { return $true }
    if ($item.PSIsContainer) {
        foreach ($child in Get-ChildItem -LiteralPath $path -Recurse -Force -ErrorAction SilentlyContinue) {
            if (($child.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) { return $true }
        }
    }
    return $false
}

function Restore-PathSafely([string]$source, [string]$dest, [string]$label) {    if (-not (Test-Path -LiteralPath $source)) {
        throw "恢复 $label 失败：备份不存在 $source"
    }
    if (-not (Resolve-TargetPath (Get-TargetRelativePath $dest))) {
        throw "恢复 $label 失败：目标不在安装根内 $dest"
    }
    if (Test-ContainsReparsePoint $source) {
        throw "恢复 $label 失败：备份中含符号链接/联接点 $source"
    }
    if ((Test-Path -LiteralPath $dest) -and (Test-ContainsReparsePoint $dest)) {
        throw "恢复 $label 失败：目标中含符号链接/联接点 $dest"
    }

    $temp = "$dest.restore-$stamp"
    if (Test-Path -LiteralPath $temp) {
        Remove-Item -LiteralPath $temp -Recurse -Force
    }
    try {
        if ((Get-Item -LiteralPath $source).PSIsContainer) {
            Copy-Item -LiteralPath $source -Destination $temp -Recurse -Force
        }
        else {
            Copy-Item -LiteralPath $source -Destination $temp -Force
        }
        if (-not (Test-Path -LiteralPath $temp)) {
            throw "临时副本未生成"
        }
    }
    catch {
        throw "恢复 $label 失败：先复制备份到临时位置时出错；原备份仍在 $source。$($_.Exception.Message)"
    }

    try {
        if (Test-Path -LiteralPath $dest) {
            Remove-Item -LiteralPath $dest -Recurse -Force
        }
        $parent = Split-Path -Parent $dest
        if ($parent -and -not (Test-Path -LiteralPath $parent)) {
            New-Item -ItemType Directory -Path $parent -Force | Out-Null
        }
        Move-Item -LiteralPath $temp -Destination $dest -Force
    }
    catch {
        throw "恢复 $label 失败：临时副本保留在 $temp，原备份仍在 $source。$($_.Exception.Message)"
    }

    try {
        Remove-Item -LiteralPath $source -Recurse -Force
    }
    catch {
        Write-Host "[WARN] 恢复完成，但无法删除原备份 $source：$($_.Exception.Message)" -ForegroundColor Yellow
    }
    Write-Host "恢复 $label（来自首次安装前备份）"
}

function Test-OwnedPath([string]$path) {
    if (-not $script:HasMarker) { return $false }
    $rel = Get-TargetRelativePath $path
    if (-not $rel) { return $false }

    $expected = @{}
    foreach ($prop in $script:Marker.files.PSObject.Properties) {
        if ($prop.Name -eq $rel -or $prop.Name.StartsWith($rel + '/')) {
            $expected[$prop.Name] = [string]$prop.Value
        }
    }
    if ($expected.Count -eq 0) { return $false }

    $item = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
    if (-not $item) { return $false }
    if (Test-ContainsReparsePoint $path) { return $false }

    if (-not $item.PSIsContainer) {
        if ($expected.Count -ne 1 -or -not $expected.ContainsKey($rel)) { return $false }
        $actualHash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
        return ($actualHash -eq $expected[$rel])
    }

    $actual = @{}
    foreach ($f in Get-ChildItem -LiteralPath $path -Recurse -File -Force) {
        $r = Get-TargetRelativePath $f.FullName
        if ($r) { $actual[$r] = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash }
    }
    if ($actual.Count -ne $expected.Count) { return $false }
    foreach ($key in $expected.Keys) {
        if (-not $actual.ContainsKey($key) -or $actual[$key] -ne $expected[$key]) { return $false }
    }
    return $true
}

function Get-OriginalBackupPath([string]$path) {
    if (-not $script:HasMarker -or -not $script:Marker.originalBackups) { return $null }
    $rel = Get-TargetRelativePath $path
    if (-not $rel) { return $null }
    $prop = $script:Marker.originalBackups.PSObject.Properties[$rel]
    if (-not $prop) { return $null }
    $value = [string]$prop.Value
    if ([string]::IsNullOrWhiteSpace($value)) { return $null }
    $resolved = Resolve-TargetPath $value
    if (-not $resolved) {
        throw "安装标记中的原始备份路径越界，拒绝继续：$value"
    }
    return $resolved
}

function Restore-OrRemove([string]$path, [string]$label) {
    if (-not (Test-Path $path)) { return }

    if (-not $script:HasMarker) {
        Write-Host "[保留] 没有安装标记，无法确认 $label 属于本包，跳过" -ForegroundColor Yellow
        $script:UnsafeSkips++
        return
    }
    if (-not (Test-OwnedPath $path)) {
        Write-Host "[保留] $label 当前内容与本包安装记录不一致（你改过或加入了文件），跳过" -ForegroundColor Yellow
        $script:UnsafeSkips++
        return
    }

    $originalBackup = Get-OriginalBackupPath $path
    if ($originalBackup) {
        if (-not (Test-Path $originalBackup)) {
            Write-Host "[保留] 安装标记记录的原始备份不存在：$originalBackup；不删除 $label" -ForegroundColor Yellow
            $script:UnsafeSkips++
            return
        }
        if ($DryRun) {
            Write-Host "[dry] 恢复 $originalBackup -> $path，并删除备份"
        }
        else {
            Restore-PathSafely $originalBackup $path $label
        }
        return
    }

    if ($DryRun) { Write-Host "[dry] 删除 $path（安装前不存在，无备份可恢复）" }
    else { Remove-Item -LiteralPath $path -Recurse -Force; Write-Host "删除 $label（安装前不存在，无备份可恢复）" }
}

Write-Host "卸载 FLASH 攻占屎山：$Target" -ForegroundColor Cyan
if ($DryRun) { Write-Host '（试运行，不删除任何文件）' -ForegroundColor Yellow }
if (-not $script:HasMarker) {
    Write-Host '[安全] 未找到本包安装标记；不会按名字删除任何技能或策略。' -ForegroundColor Yellow
}

$skillsDir = Join-Path $Target 'skills'

# 1. 本包安装的通用技能
foreach ($s in $managedSkills) {
    $p = Join-Path $skillsDir $s
    if (-not (Test-Path $p)) { continue }

    if ($RestoreBackup) {
        Restore-OrRemove $p "技能 $s"
        continue
    }

    if (-not $script:HasMarker) {
        Write-Host "[保留] 没有安装标记，无法确认技能 $s 属于本包，跳过" -ForegroundColor Yellow
        $script:UnsafeSkips++
        continue
    }
    if (-not (Test-OwnedPath $p)) {
        Write-Host "[保留] 技能 $s 当前内容与本包安装记录不一致，跳过" -ForegroundColor Yellow
        $script:UnsafeSkips++
        continue
    }

    if ($DryRun) { Write-Host "[dry] 删除 $p" }
    else { Remove-Item -LiteralPath $p -Recurse -Force; Write-Host "删除 $p" }
}

# 1.1 技能根目录声明文件（LICENSE / THIRD-PARTY-NOTICES.md）
foreach ($rel in $managedRootFiles) {
    $p = Join-Path $Target $rel
    if (-not (Test-Path $p)) { continue }

    if ($RestoreBackup) {
        Restore-OrRemove $p "技能声明 $rel"
        continue
    }

    if (-not $script:HasMarker) {
        Write-Host "[保留] 没有安装标记，无法确认 $rel 属于本包，跳过" -ForegroundColor Yellow
        $script:UnsafeSkips++
        continue
    }
    if (-not (Test-OwnedPath $p)) {
        Write-Host "[保留] $rel 当前内容与本包安装记录不一致，跳过" -ForegroundColor Yellow
        $script:UnsafeSkips++
        continue
    }

    if ($DryRun) { Write-Host "[dry] 删除 $p" }
    else { Remove-Item -LiteralPath $p -Force; Write-Host "删除 $p" }
}

# 2. 保护副本
$copyDir = Join-Path $skillsDir '_harness-policy'
$policy = Join-Path $Target 'AGENTS.md'
if (Test-Path $copyDir) {
    if ($RestoreBackup) {
        Restore-OrRemove $copyDir '_harness-policy 保护副本'
    }
    elseif (-not $script:HasMarker) {
        Write-Host '[保留] 没有安装标记，无法确认 _harness-policy 属于本包，跳过' -ForegroundColor Yellow
        $script:UnsafeSkips++
    }
    elseif (Test-OwnedPath $copyDir) {
        if ($DryRun) { Write-Host "[dry] 删除保护副本 $copyDir" }
        else { Remove-Item -LiteralPath $copyDir -Recurse -Force; Write-Host "删除保护副本 $copyDir" }
    }
    else {
        Write-Host '[保留] _harness-policy 当前内容与本包安装记录不一致，跳过' -ForegroundColor Yellow
        $script:UnsafeSkips++
    }
}

# 3. AGENTS.md
$originalPolicyBackup = Get-OriginalBackupPath $policy
if ($RestoreBackup) {
    if (Test-Path $policy) {
        if (-not $script:HasMarker) {
            Write-Host '[保留] 没有安装标记，无法确认 AGENTS.md 属于本包，跳过' -ForegroundColor Yellow
            $script:UnsafeSkips++
        }
        elseif (-not (Test-OwnedPath $policy)) {
            Write-Host '[保留] AGENTS.md 当前内容与本包安装记录不一致，跳过' -ForegroundColor Yellow
            $script:UnsafeSkips++
        }
        elseif ($originalPolicyBackup -and -not (Test-Path $originalPolicyBackup)) {
            Write-Host "[保留] 安装标记记录的原始策略备份不存在：$originalPolicyBackup；不删除 AGENTS.md" -ForegroundColor Yellow
            $script:UnsafeSkips++
        }
        elseif ($originalPolicyBackup) {
            if ($DryRun) { Write-Host "[dry] 恢复 $originalPolicyBackup -> AGENTS.md，并删除备份" }
            else { Restore-PathSafely $originalPolicyBackup $policy '首次安装前的 AGENTS.md' }
        }
        else {
            if ($DryRun) { Write-Host "[dry] 删除 $policy（安装前不存在，无备份可恢复）" }
            else { Remove-Item -LiteralPath $policy -Force; Write-Host '安装前没有全局策略：已删除本包写入的 AGENTS.md' }
        }
    }
    else { Write-Host '提示：没有找到 AGENTS.md（可能已卸载）' -ForegroundColor DarkGray }
}
elseif (Test-Path $policy) {
    if (-not $script:HasMarker) {
        Write-Host '[保留] 没有安装标记，无法确认 AGENTS.md 属于本包，跳过' -ForegroundColor Yellow
        $script:UnsafeSkips++
    }
    elseif (-not (Test-OwnedPath $policy)) {
        Write-Host '[保留] AGENTS.md 当前内容与本包安装记录不一致，跳过' -ForegroundColor Yellow
        $script:UnsafeSkips++
    }
    else {
        if ($DryRun) { Write-Host "[dry] 备份并删除 $policy" }
        else {
            Copy-Item -LiteralPath $policy -Destination "$policy.bak-$stamp" -Force
            Remove-Item -LiteralPath $policy -Force
            Write-Host "已备份并删除 AGENTS.md（备份: AGENTS.md.bak-$stamp）"
        }
        if ($originalPolicyBackup) { Write-Host "提示：加 -RestoreBackup 可恢复首次安装前的版本（$originalPolicyBackup）" -ForegroundColor Cyan }
        else { Write-Host '提示：安装前本机没有全局策略，无旧版可恢复' -ForegroundColor DarkGray }
    }
}
else {
    Write-Host '提示：没有找到 AGENTS.md（可能已卸载）' -ForegroundColor DarkGray
}

# 3.1 恢复已退休技能的“首次安装前”用户资产（升级时从标记继承）
if ($RestoreBackup -and $script:HasMarker -and $script:Marker.retiredOriginalBackups) {
    foreach ($prop in $script:Marker.retiredOriginalBackups.PSObject.Properties) {
        $rel = $prop.Name
        $backupRel = [string]$prop.Value
        if ([string]::IsNullOrWhiteSpace($backupRel)) { continue }
        $dest = Resolve-TargetPath $rel
        $backupPath = Resolve-TargetPath $backupRel
        if (-not $dest -or -not $backupPath) {
            Write-Host "[保留] 退休技能标记路径越界，拒绝处理：rel=$rel backup=$backupRel" -ForegroundColor Yellow
            $script:UnsafeSkips++
            continue
        }
        if ($dest -eq $backupPath) {
            Write-Host "[保留] 退休技能目标与备份路径相同，拒绝处理：$dest" -ForegroundColor Yellow
            $script:UnsafeSkips++
            continue
        }
        if (Test-Path $dest) {
            Write-Host "[保留] 退休技能目标已存在，不覆盖：$dest" -ForegroundColor Yellow
            $script:UnsafeSkips++
            continue
        }
        if (-not (Test-Path $backupPath)) {
            Write-Host "[保留] 退休技能原始备份不存在：$backupPath" -ForegroundColor Yellow
            $script:UnsafeSkips++
            continue
        }
        if ($DryRun) { Write-Host "[dry] 恢复退休技能 $dest（来自 $backupPath）" }
        else {
            Restore-PathSafely $backupPath $dest "退休技能 $rel"
        }
    }
}

# 4. 全部处理完才移除安装标记；有跳过则保留，方便下次核对
if ($script:HasMarker -and $script:UnsafeSkips -eq 0) {
    if ($DryRun) { Write-Host "[dry] 删除安装标记 $markerPath" }
    else {
        Remove-Item -LiteralPath $markerPath -Force
        Write-Host '已删除安装标记'
    }
}
elseif ($script:UnsafeSkips -gt 0) {
    Write-Host "[保留] 安装标记：$markerPath（有 $($script:UnsafeSkips) 个对象被跳过，需要人工确认）" -ForegroundColor Yellow
}

Write-Host ''
Write-Host '卸载完成。项目层的治理文件需要你在各自仓库里手动删除（本脚本不碰项目目录）。' -ForegroundColor Green
