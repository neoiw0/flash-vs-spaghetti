#requires -Version 7.0
<#
.SYNOPSIS
  安装后自检：验证全局策略、12 个技能、保护副本、编码与行尾全部到位。

.DESCRIPTION
  只读检查。任何一项失败都会打印实际值（不是"形状不对"），并给出可复制的修复命令。

.EXAMPLE
  pwsh -NoProfile -File verify.ps1
  pwsh -NoProfile -File verify.ps1 -Target D:\test-dsh
  pwsh -NoProfile -File verify.ps1 -Manual   # 手动复制安装，无安装标记
#>
param(
    [string]$Target = (Join-Path $env:USERPROFILE '.dsh'),
    [switch]$Manual,
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'
$PackRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$Target = [System.IO.Path]::GetFullPath($Target)
$script:Fail = 0
$script:Warn = 0

function Result([string]$status, [string]$name, [string]$detail = '', [string]$fix = '') {
    if ($Quiet -and $status -eq 'PASS') { return }
    $color = @{ PASS = 'Green'; WARN = 'Yellow'; FAIL = 'Red' }[$status]
    Write-Host ("[{0}] {1}" -f $status, $name) -ForegroundColor $color
    if ($detail) { Write-Host ("       实际: " + $detail) -ForegroundColor DarkGray }
    if ($fix) { Write-Host ("       修复: " + $fix) -ForegroundColor DarkCyan }
}

function Check([string]$name, [bool]$ok, [string]$detail = '', [string]$fix = '') {
    if ($ok) { Result 'PASS' $name $detail } else { $script:Fail++; Result 'FAIL' $name $detail $fix }
}

function Text([string]$p) { [System.IO.File]::ReadAllText($p, [System.Text.UTF8Encoding]::new($false)) }

function Check-PackageManifest {
    $manifestPath = Join-Path $PackRoot 'MANIFEST-FILES.txt'
    if (-not (Test-Path $manifestPath)) {
        Check '包源清单存在' $false $manifestPath '重新解压完整交付包'
        return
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
        if ((Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash -ne $expectedHash) { $bad += "hash 不匹配: $rel" }
        elseif ((Get-Item -LiteralPath $full).Length -ne $expectedBytes) { $bad += "字节数不匹配: $rel" }
        $count++
    }
    foreach ($f in Get-ChildItem -LiteralPath $PackRoot -Recurse -File -Force) {
        $rel = $f.FullName.Substring($PackRoot.Length).TrimStart('\', '/') -replace '\\', '/'
        if ($rel -eq 'MANIFEST-FILES.txt' -or $rel -like '.git/*') { continue }
        if (-not $expectedFiles.ContainsKey($rel)) { $bad += "未登记文件: $rel" }
    }
    Check '包源与 MANIFEST-FILES.txt 一致' ($bad.Count -eq 0) `
        ($(if ($bad.Count) { $bad -join '; ' } else { "$count 个文件 hash/字节数一致" })) `
        '重新解压完整交付包；不要使用被修改过的包源'
}


$expectedSkills = @(
    'brainstorming', 'grill-gate', 'grilling', 'read-project-index', 'receiving-code-review',
    'record-requirement', 'systematic-debugging', 'task-breakdown', 'test-driven-development',
    'unattended-mode', 'verification-before-completion', 'write-docs-zh'
)

Check-PackageManifest

Write-Host "FLASH 攻占屎山 · 自检：$Target" -ForegroundColor Cyan
Write-Host ''

# 1. 全局策略
$policy = Join-Path $Target 'AGENTS.md'
if (-not (Test-Path $policy)) {
    Result 'FAIL' '全局策略存在' $policy '先运行 install.ps1'
}
else {
    $t = Text $policy
    Check '全局策略存在且非空' ($t.Length -gt 500) "长度 $($t.Length) 字符" '重新运行 install.ps1'
    foreach ($kw in @('拷问门', '子代理当提问者', '持续拷问主线程', '至少两轮', '前沿为空', '问用户即拷问', '证据先于断言', '维护')) {
        Check "全局策略含关键条款「$kw」" ($t.Contains($kw)) '' '策略文件可能被升级覆盖：从 _harness-policy 副本恢复'
    }
    $badPhrases = @('主线程自问这一步不得省略', '重大共享改动加派只读复核 subagent')
    foreach ($bad in $badPhrases) {
        Check "全局策略不含淘汰措辞「$bad」" (-not $t.Contains($bad)) '' '重新安装 v1.2.1；不要混入 v1.1 的旧策略'
    }
    $hasPh = $t.Contains('{{USER_NICKNAME}}')
    Check '昵称占位符已替换' (-not $hasPh) ($(if ($hasPh) { '仍含 {{USER_NICKNAME}}' } else { '已替换' })) '运行 install.ps1 -Nickname <你的称呼>'
}

# 2. 技能
$skillsDir = Join-Path $Target 'skills'
foreach ($s in $expectedSkills) {
    $p = Join-Path $skillsDir "$s/SKILL.md"
    if (-not (Test-Path $p)) { Check "技能 $s" $false '缺 SKILL.md' "重新运行 install.ps1"; continue }
    $head = Text $p
    $ok = ($head -match '(?s)^---\s*\r?\nname:\s*\S+\s*\r?\ndescription:\s*\S')
    Check "技能 $s（frontmatter）" $ok ($(if ($ok) { '' } else { '缺 name/description' })) '重新复制该技能目录'
}

# 2.0 技能根目录的版权与第三方声明：安装后的技能副本必须自带
foreach ($name in @('LICENSE', 'THIRD-PARTY-NOTICES.md')) {
    $p = Join-Path $skillsDir $name
    $srcFile = Join-Path $PackRoot "global/skills/$name"
    if (-not (Test-Path $p)) {
        Check "技能根声明 $name" $false $p '重新运行 install.ps1；不要只复制技能目录'
    }
    elseif (-not (Test-Path $srcFile)) {
        Check "包内技能声明 $name" $false $srcFile '交付包不完整，重新解压'
    }
    else {
        $same = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath $srcFile -Algorithm SHA256).Hash
        Check "技能根声明 $name 与包源一致" $same ($(if ($same) { '一致' } else { '内容不同' })) '重新运行 install.ps1'
    }
}

# 2.1 v1.2.1 拷问门语义保护：防止旧版“主线程自问”混入
$gate = Join-Path $skillsDir 'grill-gate/SKILL.md'
$verifySkill = Join-Path $skillsDir 'verification-before-completion/SKILL.md'
if (Test-Path $gate) {
    $g = Text $gate
    Check 'grill-gate 写明子代理当提问者' ($g.Contains('子代理当提问者') -or $g.Contains('子代理负责提问')) '' '重新安装 v1.2.1 的 grill-gate'
    Check 'grill-gate 写明逐轮拷问主线程' ($g.Contains('持续拷问主线程')) '' '重新安装 v1.2.1 的 grill-gate'
    Check 'grill-gate 写明至少两轮' ($g.Contains('至少两轮')) '' '重新安装 v1.2.1 的 grill-gate'
    Check 'grill-gate 写明前沿为空判据' ($g.Contains('前沿状态：空')) '' '重新安装 v1.2.1 的 grill-gate'
    Check 'grill-gate 不含“一轮就空合法”旧口径' (-not $g.Contains('一轮就空是合法结果')) '' '旧口径与 v1.2.1 至少两轮要求冲突'
    Check 'grill-gate 不含“主线程发出当前轮”旧流程' (-not $g.Contains('主线程发出当前轮')) '' '旧版流程方向反了：应子代理问、主线程答'
}
if (Test-Path $verifySkill) {
    $v = Text $verifySkill
    Check 'verification-before-completion 写明三问调用 grill-gate' ($v.Contains('三问必须调用 `grill-gate`')) '' '重新安装 v1.2.1 的 verification-before-completion'
    Check 'verification-before-completion 写明子代理当提问者' ($v.Contains('子代理当提问者')) '' '重新安装 v1.2.1 的 verification-before-completion'
    Check 'verification-before-completion 写明不能一轮结束' ($v.Contains('不能一轮回复就结束')) '' '重新安装 v1.2.1 的 verification-before-completion'
}

# 2.2 已安装技能树与包源双向一致（源有、目标有、字节相同、目标无多余文件）
$srcSkills = Join-Path $PackRoot 'global/skills'
if (Test-Path $srcSkills) {
    $treeBad = @()
    $checked = 0
    $srcRelSet = @{}
    foreach ($src in Get-ChildItem $srcSkills -Recurse -File -Force) {
        $rel = $src.FullName.Substring($srcSkills.Length).TrimStart('\', '/') -replace '\\', '/'
        $srcRelSet[$rel] = $true
        $dst = Join-Path $skillsDir $rel
        if (-not (Test-Path $dst)) {
            $treeBad += "缺 $rel"
            continue
        }
        $checked++
        # 保护副本的 AGENTS.md 会在安装时替换昵称，单独由上面的逐字一致检查覆盖
        if ($rel -eq '_harness-policy/AGENTS.md') { continue }
        $srcHash = (Get-FileHash -LiteralPath $src.FullName -Algorithm SHA256).Hash
        $dstHash = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
        if ($srcHash -ne $dstHash) { $treeBad += "内容不同 $rel" }
    }

    # 反向检查：包内技能目录下不得残留源清单之外的文件
    foreach ($top in Get-ChildItem $srcSkills -Directory -Force) {
        $dstTop = Join-Path $skillsDir $top.Name
        if (-not (Test-Path $dstTop)) { continue }
        foreach ($dstFile in Get-ChildItem $dstTop -Recurse -File -Force) {
            $rel = $dstFile.FullName.Substring($skillsDir.Length).TrimStart('\', '/') -replace '\\', '/'
            if (-not $srcRelSet.ContainsKey($rel)) { $treeBad += "多余 $rel" }
        }
    }

    Check '已安装技能树与包源双向一致' ($treeBad.Count -eq 0) `
        ($(if ($treeBad.Count) { ($treeBad | Select-Object -First 8) -join '; ' } else { "核对 $checked 个源文件，目标无多余文件" })) `
        '重新运行 install.ps1；不要手工只补 SKILL.md 或遗留旧版文件'
}

# 2.3 安装标记：用于卸载时的归属校验；手动安装没有标记时只告警
$markerPath = Join-Path $Target '.flash-vs-spaghetti-install.json'
if (Test-Path $markerPath) {
    Result 'PASS' '安装标记存在' $markerPath
    try {
        $marker = Get-Content -LiteralPath $markerPath -Raw -Encoding utf8 | ConvertFrom-Json
        if ($marker.managedSkillDirs) {
            $retired = @()
            foreach ($name in $marker.managedSkillDirs) {
                if (-not (Test-Path (Join-Path $srcSkills $name))) { $retired += $name }
            }
            Check '安装标记无已退休技能' ($retired.Count -eq 0) `
                ($(if ($retired.Count) { '标记仍含: ' + ($retired -join ', ') } else { '记录与当前包技能集合一致' })) `
                '重新运行 install.ps1 清理退役技能目录'
        }
    }
    catch {
        Check '安装标记可解析' $false $_.Exception.Message '重新运行 install.ps1'
    }
}
else {
    if ($Manual) {
        Result 'WARN' '手动安装模式：无安装标记' '契约与技能存在，但卸载脚本无法按标记管理此安装' '如需脚本管理，重新运行 install.ps1'
    }
    else {
        Check '安装标记存在' $false '未找到安装标记；手动复制安装请加 -Manual' '运行 install.ps1，或用 verify.ps1 -Manual 做内容检查'
    }
}

# 3. 保护副本
$copy = Join-Path $skillsDir '_harness-policy/AGENTS.md'
if (-not (Test-Path $copy)) {
    Check '保护副本存在' $false $copy '从包内 global/skills/_harness-policy 复制'
}
elseif (Test-Path $policy) {
    $same = (Text $policy) -eq (Text $copy)
    Check '保护副本与全局策略逐字一致' $same ($(if ($same) { '一致' } else { '不一致' })) 'Copy-Item 全局策略到副本后提交'
}

# 4. 编码与行尾（抽查全局策略与每个技能）
$targets = @($policy) + (Get-ChildItem $skillsDir -Recurse -Filter '*.md' -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName)
$badBom = @(); $badCrlf = @(); $badDecode = @()
foreach ($f in $targets) {
    if (-not (Test-Path $f)) { continue }
    $bytes = [System.IO.File]::ReadAllBytes($f)
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) { $badBom += (Split-Path -Leaf $f) }
    if ([Array]::IndexOf($bytes, [byte]0x0D) -ge 0) { $badCrlf += (Split-Path -Leaf $f) }
    try { $null = [System.Text.UTF8Encoding]::new($false, $true).GetString($bytes) }
    catch { $badDecode += (Split-Path -Leaf $f) }
}
Check 'UTF-8 无 BOM' ($badBom.Count -eq 0) ($(if ($badBom.Count) { $badBom -join ', ' } else { "抽查 $($targets.Count) 个文件" })) '转存为 UTF-8 无 BOM'
Check '行尾为 LF' ($badCrlf.Count -eq 0) ($(if ($badCrlf.Count) { ($badCrlf | Select-Object -First 5) -join ', ' } else { '' })) '用 git 配置 core.autocrlf=false 或编辑器转 LF'
Check 'UTF-8 解码合法' ($badDecode.Count -eq 0) ($(if ($badDecode.Count) { $badDecode -join ', ' } else { '' })) '文件含非法字节，重新保存'

# 5. 本机路径残留
$hits = @()
foreach ($f in $targets) {
    if (-not (Test-Path $f)) { continue }
    $c = Text $f
    foreach ($m in [regex]::Matches($c, '[A-Za-z]:\\\\?(Users|Documents and Settings)[^\s|）)]*')) { $hits += "$(Split-Path -Leaf $f): $($m.Value)" }
}
Check '技能与策略无本机绝对路径' ($hits.Count -eq 0) ($(if ($hits.Count) { ($hits | Select-Object -First 5) -join '; ' } else { '' })) '本机路径只应出现在 LOCAL-ENVIRONMENT.md'

# 汇总
Write-Host ''
if ($script:Fail -eq 0) {
    Write-Host '自检通过，可以开始使用。' -ForegroundColor Green
    Write-Host '提示：全局层每台机器装一次；项目层要每个仓库单独运行 init-project.ps1。' -ForegroundColor Cyan
    exit 0
}
else {
    Write-Host "自检失败：$($script:Fail) 项" -ForegroundColor Red
    exit 1
}

