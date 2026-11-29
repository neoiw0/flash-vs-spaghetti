#requires -Version 7.0
<#
.SYNOPSIS
  安装 FLASH 攻占屎山到本机 DSH 目录（默认 %USERPROFILE%\.dsh）。

.DESCRIPTION
  做四件事：
    1. 备份现有 ~/.dsh/AGENTS.md（带时间戳），再安装包内全局策略；
    2. 把 12 个通用技能复制到 ~/.dsh/skills/（已存在的目录先备份）；
    3. 安装 _harness-policy 保护副本（供升级覆盖后恢复）；
    4. 把 {{USER_NICKNAME}} 替换成你给的称呼。

  默认不安装 optional/ 里的个人化可选段；需要时按 README 手动追加。

.EXAMPLE
  pwsh -NoProfile -File install.ps1 -Nickname 老王
  pwsh -NoProfile -File install.ps1 -Nickname 老王 -DryRun
  pwsh -NoProfile -File install.ps1 -Nickname 老王 -Target D:\test-dsh
#>
param(
    [string]$Target = (Join-Path $env:USERPROFILE '.dsh'),
    [string]$Nickname = '你',
    [switch]$DryRun,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$PackRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$Target = [System.IO.Path]::GetFullPath($Target)
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$script:actions = @()

function Step([string]$msg) {
    $script:actions += $msg
    Write-Host ("  " + $msg)
}

function Ensure-Dir([string]$path) {
    if (-not (Test-Path $path)) {
        if ($DryRun) { Step "[dry] 创建目录 $path" } else { New-Item -ItemType Directory -Path $path -Force | Out-Null; Step "创建目录 $path" }
    }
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

function Backup-IfExists([string]$path) {
    if (Test-Path $path) {
        if (Test-ContainsReparsePoint $path) {
            throw "检测到符号链接/联接点，拒绝备份或覆盖：$path"
        }
        $bak = "$path.bak-$stamp"
        if ($DryRun) { Step "[dry] 备份 $path -> $bak" }
        else {
            if ((Get-Item -LiteralPath $path).PSIsContainer) {
                Copy-Item -LiteralPath $path -Destination $bak -Recurse -Force
            }
            else {
                Copy-Item -LiteralPath $path -Destination $bak -Force
            }
            Step "备份 $path -> $(Split-Path -Leaf $bak)"
        }
        return $bak
    }
    return $null
}

function Get-TargetRel([string]$path) {
    $full = [System.IO.Path]::GetFullPath($path)
    $root = $Target.TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar
    if (-not $full.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase)) { return $null }
    return ($full.Substring($root.Length) -replace '\\', '/')
}

function Test-PathAgainstMarker([string]$path, $marker) {
    if (-not $marker -or -not $marker.files) { return $false }
    $rel = Get-TargetRel $path
    if (-not $rel) { return $false }
    $expected = @{}
    foreach ($prop in $marker.files.PSObject.Properties) {
        if ($prop.Name -eq $rel -or $prop.Name.StartsWith($rel + '/')) {
            $expected[$prop.Name] = [string]$prop.Value
        }
    }
    if ($expected.Count -eq 0) { return $false }
    $item = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
    if (-not $item) { return $false }
    if (-not $item.PSIsContainer) {
        if ($expected.Count -ne 1 -or -not $expected.ContainsKey($rel)) { return $false }
        return ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -eq $expected[$rel])
    }
    $actual = @{}
    foreach ($f in Get-ChildItem -LiteralPath $path -Recurse -File -Force) {
        $r = Get-TargetRel $f.FullName
        if ($r) { $actual[$r] = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash }
    }
    if ($actual.Count -ne $expected.Count) { return $false }
    foreach ($key in $expected.Keys) {
        if (-not $actual.ContainsKey($key) -or $actual[$key] -ne $expected[$key]) { return $false }
    }
    return $true
}

function Test-PackageManifest {
    $manifestPath = Join-Path $PackRoot 'MANIFEST-FILES.txt'
    if (-not (Test-Path $manifestPath)) {
        throw "包源缺少 MANIFEST-FILES.txt，拒绝安装：$manifestPath"
    }
    $bad = @()
    $count = 0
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
        $actualHash = (Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash
        $actualBytes = (Get-Item -LiteralPath $full).Length
        if ($actualHash -ne $expectedHash) { $bad += "hash 不匹配: $rel" }
        elseif ($actualBytes -ne $expectedBytes) { $bad += "字节数不匹配: $rel" }
        $count++
    }
    foreach ($f in Get-ChildItem -LiteralPath $PackRoot -Recurse -File -Force) {
        $rel = $f.FullName.Substring($PackRoot.Length).TrimStart('\', '/') -replace '\\', '/'
        if ($rel -eq 'MANIFEST-FILES.txt' -or $rel -like '.git/*') { continue }
        if (-not $expectedFiles.ContainsKey($rel)) { $bad += "未登记文件: $rel" }
    }
    if ($bad.Count) {
        throw ("包源清单校验失败（{0} 项）：{1}" -f $bad.Count, ($bad -join '; '))
    }
    Step "包源清单校验通过（$count 个文件）"
}

function Record-PreInstallBackup([string]$path, [string]$rel, [bool]$previousOwned) {
    if ($previousOwned) {
        # 已是本包上一版：不要用上一版包文件覆盖“首次安装前”的用户备份
        if ($prevOriginalBackups.ContainsKey($rel)) { $script:originalBackups[$rel] = $prevOriginalBackups[$rel] }
        else { $script:originalBackups[$rel] = $null }
        return
    }
    if (Test-Path $path) {
        if ($prevMarker) {
            throw "检测到 $rel 已被本包安装后又改过。为防数据丢失，安装中止；请先手动备份并移除该对象，再重新安装。"
        }
        $bak = Backup-IfExists $path
        $script:originalBackups[$rel] = if ($bak) { Get-TargetRel $bak } else { $null }
    }
    else {
        if ($prevMarker -and $prevOriginalBackups.ContainsKey($rel)) { $script:originalBackups[$rel] = $prevOriginalBackups[$rel] }
        else { $script:originalBackups[$rel] = $null }
    }
}

function Get-ManagedSkillNames($marker) {
    if (-not $marker) { return @() }
    if ($marker.managedSkillDirs) { return @($marker.managedSkillDirs) }
    $names = @()
    foreach ($prop in $marker.files.PSObject.Properties) {
        if ($prop.Name -match '^skills/([^/]+)/') { $names += $Matches[1] }
    }
    return @($names | Select-Object -Unique)
}

$script:modifiedPaths = @()
$script:retiredBackups = @()
$script:rollbackBackups = @()
$script:retiredOriginalBackups = [ordered]@{}

function Add-ModifiedPath([string]$path, [string]$rel) {
    $rollback = $null
    if (-not $DryRun -and (Test-Path $path)) {
        if (Test-ContainsReparsePoint $path) {
            throw "检测到符号链接/联接点，拒绝替换或删除：$path"
        }
        $rollback = "$path.rollback-$stamp"
        if ((Get-Item -LiteralPath $path).PSIsContainer) {
            Copy-Item -LiteralPath $path -Destination $rollback -Recurse -Force
        }
        else {
            Copy-Item -LiteralPath $path -Destination $rollback -Force
        }
        $script:rollbackBackups += $rollback
    }
    $script:modifiedPaths += [pscustomobject]@{ Path = $path; Rollback = $rollback }
}

function Invoke-Rollback {
    for ($i = $script:modifiedPaths.Count - 1; $i -ge 0; $i--) {
        $item = $script:modifiedPaths[$i]
        try {
            if (Test-Path $item.Path) { Remove-Item -LiteralPath $item.Path -Recurse -Force }
            if ($item.Rollback -and (Test-Path $item.Rollback)) {
                if ((Get-Item -LiteralPath $item.Rollback).PSIsContainer) {
                    Copy-Item -LiteralPath $item.Rollback -Destination $item.Path -Recurse -Force
                }
                else {
                    Copy-Item -LiteralPath $item.Rollback -Destination $item.Path -Force
                }
            }
        }
        catch {
            Write-Host "[WARN] 回滚 $($item.Path) 失败：$($_.Exception.Message)" -ForegroundColor Yellow
        }
    }
}

Write-Host "FLASH 攻占屎山 · 安装" -ForegroundColor Cyan
Write-Host "  包目录 : $PackRoot"
Write-Host "  目标   : $Target"
Write-Host "  昵称   : $Nickname"
if ($DryRun) { Write-Host "  模式   : 试运行（不写任何文件）" -ForegroundColor Yellow }
Write-Host ''

# 0. 前置校验
$required = @(
    'global/AGENTS.md',
    'global/skills',
    'global/skills/_harness-policy/AGENTS.md',
    'global/skills/LICENSE',
    'global/skills/THIRD-PARTY-NOTICES.md'
)
foreach ($r in $required) {
    if (-not (Test-Path (Join-Path $PackRoot $r))) {
        Write-Host "[FAIL] 包不完整，缺少 $r" -ForegroundColor Red
        exit 1
    }
}

Test-PackageManifest

# 1. 目标目录
Ensure-Dir $Target
Ensure-Dir (Join-Path $Target 'skills')

# 1.1 读取上一版安装标记：用于保留“首次安装前”的备份路径
$markerPath = Join-Path $Target '.flash-vs-spaghetti-install.json'
$prevMarker = $null
$prevOriginalBackups = @{}
if (Test-Path $markerPath) {
    try {
        $prevMarker = Get-Content -LiteralPath $markerPath -Raw -Encoding utf8 | ConvertFrom-Json
        if ($prevMarker.originalBackups) {
            foreach ($prop in $prevMarker.originalBackups.PSObject.Properties) {
                $prevOriginalBackups[$prop.Name] = [string]$prop.Value
            }
        }
        if ($prevMarker.retiredOriginalBackups) {
            foreach ($prop in $prevMarker.retiredOriginalBackups.PSObject.Properties) {
                $script:retiredOriginalBackups[$prop.Name] = [string]$prop.Value
            }
        }
        Step '检测到上一版安装标记：保留首次安装前的备份路径'
    }
    catch {
        Write-Host "[WARN] 上一版安装标记无法解析，按首次安装处理：$markerPath" -ForegroundColor Yellow
        $prevMarker = $null
        $prevOriginalBackups = @{}
    }
}
$script:originalBackups = [ordered]@{}

# 2. 全局策略
$srcPolicy = Join-Path $PackRoot 'global/AGENTS.md'
$dstPolicy = Join-Path $Target 'AGENTS.md'
$policyExistedBefore = if ($prevMarker) { [bool]$prevMarker.policyExistedBefore } else { Test-Path $dstPolicy }
$prevOwnedPolicy = if ($prevMarker) { Test-PathAgainstMarker $dstPolicy $prevMarker } else { $false }
$oldMarkerBytes = if (Test-Path $markerPath) { [System.IO.File]::ReadAllBytes($markerPath) } else { $null }
try {
Record-PreInstallBackup $dstPolicy 'AGENTS.md' $prevOwnedPolicy
Add-ModifiedPath $dstPolicy 'AGENTS.md'
if ($prevOwnedPolicy) { Step '检测到上一版全局策略：保留首次安装前的备份' }
elseif (Test-Path $dstPolicy) { Step '检测到已有全局策略：已备份为 .bak-<时间戳> 后覆盖（对比备份即可看到差异）' }
if ($DryRun) {
    Step "[dry] 写入 $dstPolicy（昵称=$Nickname）"
} else {
    $content = [System.IO.File]::ReadAllText($srcPolicy, [System.Text.UTF8Encoding]::new($false))
    $content = $content.Replace('{{USER_NICKNAME}}', $Nickname)
    [System.IO.File]::WriteAllText($dstPolicy, $content, [System.Text.UTF8Encoding]::new($false))
    Step "写入 $dstPolicy"
}

# 3. 技能（_harness-policy 不是技能，单独处理）
$srcSkills = Join-Path $PackRoot 'global/skills'
$dstSkills = Join-Path $Target 'skills'
$installed = @()
$installedRootFiles = @()
foreach ($dir in Get-ChildItem $srcSkills -Directory | Where-Object { $_.Name -notlike '_*' }) {
    $dst = Join-Path $dstSkills $dir.Name
    $rel = "skills/$($dir.Name)"
    $prevOwned = if ($prevMarker) { Test-PathAgainstMarker $dst $prevMarker } else { $false }
    Record-PreInstallBackup $dst $rel $prevOwned
    Add-ModifiedPath $dst $rel
    if (-not $DryRun -and (Test-Path $dst)) { Remove-Item -LiteralPath $dst -Recurse -Force }
    if ($DryRun) { Step "[dry] 复制技能 $($dir.Name)" }
    else {
        Copy-Item $dir.FullName $dst -Recurse -Force
        Step "复制技能 $($dir.Name)"
    }
    $installed += $dir.Name
}

# 3.1 清理上一版存在、当前版本已删除的顶层技能目录
$currentManaged = @($installed + '_harness-policy')
$prevManaged = Get-ManagedSkillNames $prevMarker
foreach ($oldName in $prevManaged) {
    if ($currentManaged -contains $oldName) { continue }
    $oldDir = Join-Path $dstSkills $oldName
    if (-not (Test-Path $oldDir)) { continue }
    if ($prevMarker -and (Test-PathAgainstMarker $oldDir $prevMarker)) {
        $oldRel = "skills/$oldName"
        if ($prevOriginalBackups.ContainsKey($oldRel) -and -not [string]::IsNullOrWhiteSpace([string]$prevOriginalBackups[$oldRel])) {
            $script:retiredOriginalBackups[$oldRel] = $prevOriginalBackups[$oldRel]
        }
        if ($DryRun) { Step "[dry] 移除已退休技能 $oldName" }
        else {
            $oldBak = Backup-IfExists $oldDir
            $script:modifiedPaths += [pscustomobject]@{ Path = $oldDir; Rollback = $oldBak }
            if ($oldBak) { $script:retiredBackups += $oldBak }
            Remove-Item -LiteralPath $oldDir -Recurse -Force
            Step "移除已退休技能 $oldName"
        }
    }
    else {
        throw "上一版技能 $oldName 已被修改，无法安全清理；请先手动备份并移除该目录，再重新安装。"
    }
}

# 4. 保护副本（策略文件的权威镜像，不是技能；昵称必须与全局策略同步替换）
$srcPolicyDir = Join-Path $srcSkills '_harness-policy'
$dstPolicyDir = Join-Path $dstSkills '_harness-policy'
$policyCopy = Join-Path $dstPolicyDir 'AGENTS.md'
if (Test-Path $srcPolicyDir) {
    $rel = 'skills/_harness-policy'
    $prevOwned = if ($prevMarker) { Test-PathAgainstMarker $dstPolicyDir $prevMarker } else { $false }
    Record-PreInstallBackup $dstPolicyDir $rel $prevOwned
    Add-ModifiedPath $dstPolicyDir $rel
    if (-not $DryRun -and (Test-Path $dstPolicyDir)) { Remove-Item -LiteralPath $dstPolicyDir -Recurse -Force }
    if ($DryRun) { Step '[dry] 复制保护副本 _harness-policy' }
    else {
        Copy-Item $srcPolicyDir $dstPolicyDir -Recurse -Force
        $c = [System.IO.File]::ReadAllText($policyCopy, [System.Text.UTF8Encoding]::new($false))
        [System.IO.File]::WriteAllText($policyCopy, $c.Replace('{{USER_NICKNAME}}', $Nickname), [System.Text.UTF8Encoding]::new($false))
        Step '复制保护副本 _harness-policy'
    }
}

# 4.1 技能根目录声明文件：让安装后的技能副本自带 LICENSE 与第三方声明
# 这些文件不属于任何单个技能目录，但必须随技能树一起复制，满足 MIT 的随附声明要求。
foreach ($file in @(Get-ChildItem $srcSkills -File -Force)) {
    $dst = Join-Path $dstSkills $file.Name
    $rel = "skills/$($file.Name)"
    $prevOwned = if ($prevMarker) { Test-PathAgainstMarker $dst $prevMarker } else { $false }
    Record-PreInstallBackup $dst $rel $prevOwned
    Add-ModifiedPath $dst $rel
    if (-not $DryRun -and (Test-Path $dst)) {
        if ((Get-Item -LiteralPath $dst).PSIsContainer) {
            throw "目标 $dst 是目录，无法安装同名声明文件；请先手动处理"
        }
        Remove-Item -LiteralPath $dst -Force
    }
    if ($DryRun) {
        Step "[dry] 复制技能声明 $($file.Name)"
    }
    else {
        Copy-Item -LiteralPath $file.FullName -Destination $dst -Force
        Step "复制技能声明 $($file.Name)"
    }
    $installedRootFiles += $file.Name
}

# 5. 校验副本与全局策略逐字一致
if (Test-Path $policyCopy) {
    if ($DryRun) { Step "[dry] 校验保护副本与全局策略一致" }
    else {
        $a = [System.IO.File]::ReadAllText($dstPolicy, [System.Text.UTF8Encoding]::new($false))
        $b = [System.IO.File]::ReadAllText($policyCopy, [System.Text.UTF8Encoding]::new($false))
        if ($a -ne $b) { Write-Host "[WARN] 保护副本与全局策略不一致，请同步" -ForegroundColor Yellow }
        else { Step '保护副本与全局策略逐字一致' }
    }
}

# 6. 安装标记：卸载时只按标记和哈希判定归属，避免误删用户自建的同名目录/策略
if (-not $DryRun) {
    $markerPath = Join-Path $Target '.flash-vs-spaghetti-install.json'
    $records = [ordered]@{}
    $records['AGENTS.md'] = (Get-FileHash -LiteralPath $dstPolicy -Algorithm SHA256).Hash
    foreach ($name in @($installed + '_harness-policy')) {
        $dirPath = Join-Path $dstSkills $name
        if (-not (Test-Path $dirPath)) { continue }
        foreach ($f in Get-ChildItem $dirPath -Recurse -File -Force) {
            $rel = $f.FullName.Substring($Target.Length).TrimStart('\', '/') -replace '\\', '/'
            $records[$rel] = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
        }
    }
    foreach ($name in $installedRootFiles) {
        $filePath = Join-Path $dstSkills $name
        if (-not (Test-Path $filePath)) { continue }
        $rel = "skills/$name"
        $records[$rel] = (Get-FileHash -LiteralPath $filePath -Algorithm SHA256).Hash
    }
    $marker = [ordered]@{
        package = 'flash-vs-spaghetti'
        version = '1.2.1'
        installedAt = (Get-Date).ToString('o')
        policyExistedBefore = [bool]$policyExistedBefore
        managedSkillDirs = @($installed + '_harness-policy')
        managedRootFiles = @($installedRootFiles | ForEach-Object { "skills/$_" })
        originalBackups = $script:originalBackups
        retiredOriginalBackups = $script:retiredOriginalBackups
        files = $records
    }
    $json = $marker | ConvertTo-Json -Depth 6
    $markerTmp = "$markerPath.tmp-$stamp"
    [System.IO.File]::WriteAllText($markerTmp, $json + "`n", [System.Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath $markerTmp -Destination $markerPath -Force
    Step "写入安装标记 $markerPath"
}
}
catch {
    Write-Host "[FAIL] 安装未完成，正在回滚已替换对象：$($_.Exception.Message)" -ForegroundColor Red
    Invoke-Rollback
    if (Test-Path variable:markerTmp) {
        if (Test-Path $markerTmp) { Remove-Item -LiteralPath $markerTmp -Force -ErrorAction SilentlyContinue }
    }
    if ($null -ne $oldMarkerBytes) {
        [System.IO.File]::WriteAllBytes($markerPath, $oldMarkerBytes)
    }
    elseif (Test-Path $markerPath) {
        Remove-Item -LiteralPath $markerPath -Force -ErrorAction SilentlyContinue
    }
    throw
}

foreach ($oldBak in @($script:retiredBackups + $script:rollbackBackups)) {
    if ($oldBak -and (Test-Path $oldBak)) { Remove-Item -LiteralPath $oldBak -Recurse -Force }
}

# 5. 汇总
Write-Host ''
Write-Host "完成：安装 $($installed.Count) 个技能 + $($installedRootFiles.Count) 份技能声明 + 1 个保护副本目录" -ForegroundColor Green
Write-Host "下一步：pwsh -NoProfile -File verify.ps1 -Target `"$Target`"" -ForegroundColor Cyan
if ($DryRun) { Write-Host "（试运行未写任何文件）" -ForegroundColor Yellow }

