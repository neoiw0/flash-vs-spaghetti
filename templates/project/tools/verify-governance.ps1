#requires -Version 7.0
<#
.SYNOPSIS
  项目治理自检（只读）。检查契约文件、活动卡必填字段、状态一致性、技能格式、本机路径残留。

.DESCRIPTION
  这是「开箱即用」包里最小可运行的门禁。它不替代你项目的完整构建/测试门禁，
  只保证治理文件本身不撒谎：文件在、字段填了、状态不互相矛盾、没有本机路径混进来。

  判据锚定事实，不锚定书写：检查的是「事做没做」，失败时打印实际读到的值。

.EXAMPLE
  pwsh -NoProfile -File tools/verify-governance.ps1
  pwsh -NoProfile -File tools/verify-governance.ps1 -ActivityCard Governance/Active/ROUND-20261025-demo.md
#>
param(
    [string]$Root = (Get-Location).Path,
    [string]$ActivityCard = '',
    [switch]$FormatOnly,
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'
$script:Failures = 0
$script:Warnings = 0

function Write-Result {
    param([string]$Status, [string]$Name, [string]$Detail = '', [string]$Fix = '')
    if ($Quiet -and $Status -eq 'PASS') { return }
    $color = switch ($Status) {
        'PASS' { 'Green' }
        'WARN' { 'Yellow' }
        'FAIL' { 'Red' }
        default { 'Gray' }
    }
    Write-Host ("[{0}] {1}" -f $Status, $Name) -ForegroundColor $color
    if ($Detail) { Write-Host ("       实际: " + $Detail) -ForegroundColor DarkGray }
    if ($Fix) { Write-Host ("       修复: " + $Fix) -ForegroundColor DarkCyan }
}

function Add-Check {
    param([string]$Name, [bool]$Ok, [string]$Detail = '', [string]$Fix = '')
    if ($Ok) { Write-Result -Status 'PASS' -Name $Name -Detail $Detail }
    else { $script:Failures++; Write-Result -Status 'FAIL' -Name $Name -Detail $Detail -Fix $Fix }
}

function Add-Warn {
    param([string]$Name, [string]$Detail = '', [string]$Fix = '')
    $script:Warnings++
    Write-Result -Status 'WARN' -Name $Name -Detail $Detail -Fix $Fix
}

function Read-Text([string]$Path) {
    return [System.IO.File]::ReadAllText($Path, [System.Text.UTF8Encoding]::new($false))
}

# ---------- 1. 契约文件齐全 ----------
$contractFiles = @(
    'AGENTS.md', 'REQUIREMENT-ROUTER.md', 'PROJECT-LEDGER.md',
    'BATCH-REPAIR-SOP.md', 'BATCH-TEMPLATE.md', 'GOVERNANCE-SKILLS-MAP.md',
    'TESTING.md', 'LOCAL-ENVIRONMENT.md', 'LOCAL-PITFALLS.md',
    'docs/architecture/INDEX.md', 'docs/design/ASSUMPTIONS.md'
)
$missing = @()
foreach ($f in $contractFiles) {
    if (-not (Test-Path (Join-Path $Root $f))) { $missing += $f }
}
Add-Check -Name "契约文件齐全（$($contractFiles.Count) 份）" -Ok ($missing.Count -eq 0) `
    -Detail ($(if ($missing.Count) { '缺: ' + ($missing -join ', ') } else { "$($contractFiles.Count)/$($contractFiles.Count)" })) `
    -Fix '用治理包 templates/project/ 补齐缺失文件'

# ---------- 2. 占位符残留 ----------
$placeholderHits = @()
foreach ($f in @('AGENTS.md', 'PROJECT-LEDGER.md', 'GOVERNANCE-SKILLS-MAP.md')) {
    $p = Join-Path $Root $f
    if (Test-Path $p) {
        $text = Read-Text $p
        foreach ($m in [regex]::Matches($text, '\{\{[A-Z0-9_]+\}\}')) {
            $placeholderHits += "${f}: $($m.Value)"
        }
    }
}
Add-Check -Name '治理文件无未替换占位符' -Ok ($placeholderHits.Count -eq 0) `
    -Detail ($(if ($placeholderHits.Count) { ($placeholderHits -join '; ') } else { '' })) `
    -Fix '把 {{PROJECT_NAME}} 等替换成本项目事实'

# ---------- 3. 治理文件里的本机绝对路径 ----------
$pathHits = @()
foreach ($f in ($contractFiles | Where-Object { Test-Path (Join-Path $Root $_) })) {
    $text = Read-Text (Join-Path $Root $f)
    foreach ($m in [regex]::Matches($text, '[A-Za-z]:\\\\?(Users|Documents and Settings)[^\s|）)]*')) {
        $pathHits += "${f}: $($m.Value)"
    }
}
Add-Check -Name '治理文件无本机绝对路径' -Ok ($pathHits.Count -eq 0) `
    -Detail ($(if ($pathHits.Count) { ($pathHits -join '; ') } else { '' })) `
    -Fix '本机路径统一写进 LOCAL-ENVIRONMENT.md，治理文件只引用文件相对路径'

# ---------- 4. 活动卡必填字段 ----------
if ($ActivityCard) {
    $cardPath = @($ActivityCard, (Join-Path $Root $ActivityCard)) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $cardPath) {
        Add-Check -Name '活动卡存在' -Ok $false -Detail $ActivityCard -Fix '检查路径；开卡从 BATCH-TEMPLATE.md 复制'
    }
    else {
        $card = Read-Text $cardPath
        $required = @('当前轮次', '当前活动类别', '整合候选状态', '唯一下一步')
        $empty = @()
        foreach ($field in $required) {
            $pattern = "\|\s*" + [regex]::Escape($field) + "\s*\|\s*([^|]*?)\s*\|"
            $m = [regex]::Match($card, $pattern)
            if (-not $m.Success -or [string]::IsNullOrWhiteSpace($m.Groups[1].Value)) {
                $empty += $field
            }
        }
        Add-Check -Name '活动卡续接状态必填字段' -Ok ($empty.Count -eq 0) `
            -Detail ($(if ($empty.Count) { '空/缺: ' + ($empty -join ', ') } else { '4/4 已填' })) `
            -Fix '在活动卡「续接状态」表填写；空值视为未开卡'

        $states = @('收集与分类', '逐类处理中', '待统一构建', '已统一构建', '已部署待集中测试', '集中测试中', '本轮测试完成')
        $sm = [regex]::Match($card, '\|\s*整合候选状态\s*\|\s*([^|]*?)\s*\|')
        # 判据锚定事实，不锚定书写：容忍反引号、全/半角空格等等价写法
        $sv = if ($sm.Success) { $sm.Groups[1].Value.Trim().Trim('`').Trim() } else { '' }
        $stateOk = $false
        foreach ($s in $states) { if ($sv.StartsWith($s)) { $stateOk = $true } }
        Add-Check -Name '整合候选状态在词表内' -Ok $stateOk -Detail "实际='$sv'" `
            -Fix ("允许值: " + ($states -join ' / '))

        $cur = [regex]::Match($card, '\|\s*当前轮次\s*\|\s*([^|]*?)\s*\|')
        $curVal = if ($cur.Success) { $cur.Groups[1].Value.Trim().Trim('`').Trim() } else { '' }
        Add-Check -Name '当前轮次格式合法' -Ok ($curVal -match '^ROUND-\d{8}') `
            -Detail "实际='$curVal'" `
            -Fix '格式: ROUND-YYYYMMDD-主题'
    }
}
else {
    Add-Warn -Name '未指定活动卡' -Detail $ActivityCard -Fix '加 -ActivityCard <路径> 以检查卡面字段'
}

# ---------- 5. 项目技能格式 ----------
$skillsDir = Join-Path $Root 'skills'
if (Test-Path $skillsDir) {
    $bad = @()
    foreach ($d in Get-ChildItem $skillsDir -Directory) {
        $skillMd = Join-Path $d.FullName 'SKILL.md'
        if (-not (Test-Path $skillMd)) { $bad += "$($d.Name): 缺 SKILL.md"; continue }
        $head = (Read-Text $skillMd)
        if ($head -notmatch '(?s)^---\s*\r?\nname:\s*\S+\s*\r?\ndescription:\s*\S' ) {
            $bad += "$($d.Name): frontmatter 缺 name/description"
        }
    }
    Add-Check -Name '项目技能 frontmatter 合法' -Ok ($bad.Count -eq 0) `
        -Detail ($(if ($bad.Count) { $bad -join '; ' } else { "检查 $((Get-ChildItem $skillsDir -Directory).Count) 个技能" })) `
        -Fix '在 SKILL.md 顶部补 ---/name/description/---'

    $notice = Join-Path $skillsDir 'THIRD-PARTY-NOTICES.md'
    $license = Join-Path $skillsDir 'LICENSE'
    $noticeOk = (Test-Path $notice) -and (Test-Path $license)
    Add-Check -Name '项目技能携带许可与第三方声明' -Ok $noticeOk `
        -Detail ($(if ($noticeOk) { 'skills/LICENSE + skills/THIRD-PARTY-NOTICES.md' } else { "缺: $((@('LICENSE','THIRD-PARTY-NOTICES.md') | Where-Object { -not (Test-Path (Join-Path $skillsDir $_)) }) -join ', ')" })) `
        -Fix '从治理包 templates/project/ 重新运行 init-project.ps1；不要只复制技能目录'
}

# ---------- 6. 台账与卡片的轮次一致 ----------
if ($ActivityCard -and (Test-Path (Join-Path $Root 'PROJECT-LEDGER.md'))) {
    $ledger = Read-Text (Join-Path $Root 'PROJECT-LEDGER.md')
    $cardPath2 = @($ActivityCard, (Join-Path $Root $ActivityCard)) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if ($cardPath2) {
        $cardText = Read-Text $cardPath2
        $cardRound = ([regex]::Match($cardText, '\|\s*当前轮次\s*\|\s*([^|]*?)\s*\|')).Groups[1].Value.Trim().Trim('`').Trim()
        $ledgerRound = ([regex]::Match($ledger, '\|\s*当前轮次\s*\|\s*([^|]*?)\s*\|')).Groups[1].Value.Trim().Trim('`').Trim()
        $ok = ($ledgerRound -ne '' -and $ledgerRound -eq $cardRound)
        Add-Check -Name '台账与活动卡当前轮次一致' -Ok $ok `
            -Detail "台账='$ledgerRound' 卡='$cardRound'" `
            -Fix '台账 §3 当前轮次快照必须与活动卡顶部一致；不一致立即修正（两个地方各记一份=双写者）'
    }
}

# ---------- 汇总 ----------
Write-Host ''
if ($script:Failures -eq 0) {
    Write-Host ("治理自检通过（警告 $($script:Warnings) 条）") -ForegroundColor Green
    exit 0
}
else {
    Write-Host ("治理自检失败：$($script:Failures) 项失败，$($script:Warnings) 条警告") -ForegroundColor Red
    exit 1
}
