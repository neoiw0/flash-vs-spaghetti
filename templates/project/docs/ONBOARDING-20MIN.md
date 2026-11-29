# 20 分钟演练：跑通一次最小闭环

> 目的：**先跑一遍，再决定要不要用**。这篇文档带你在自己的仓库里走完「发现问题 → 建卡 → 门禁检查 → 改一处 → 收口」的最小闭环。
> 全程不需要读 `BATCH-REPAIR-SOP.md` 或任何技能文件——那些等你真的遇到复杂问题时再看。
> 本次演练在一台 Windows 机器上实测：初始化 0.3 秒、建卡 0.3 秒、门禁检查 1 秒内返回。

## 前置（1 分钟）

```powershell
# 在治理包根目录执行，把路径换成你的仓库
pwsh -NoProfile -File init-project.ps1 -Path D:\code\my-repo -Name 我的项目
```

会铺下 32 个文件（含 `skills/LICENSE` 与 `skills/THIRD-PARTY-NOTICES.md`）。**不用一次读完**：首周只读 `AGENTS.md`、`PROJECT-LEDGER.md`、`LOCAL-ENVIRONMENT.md` 三份，知道 `Governance/Active/` 是放卡的地方就够。
> 这一步只初始化当前仓库；其他项目要各自再跑一次 `init-project.ps1`。

## 第 1 步：建一张卡（3 分钟）

在仓库根执行：

```powershell
Copy-Item BATCH-TEMPLATE.md "Governance\Active\ROUND-20261025-demo.md"
```

打开新文件，只改这四处：

| 字段 | 改成 |
|---|---|
| 当前轮次 | `ROUND-20261025-demo`（日期换成今天） |
| 当前活动类别 | `CAT-01` |
| 本轮纳入 Case | `ISSUE-01` |
| 唯一下一步 | 「取证：先确认这个问题的第一处分歧在哪」 |

其他留空。**留空是对的**——它们现在还不该有值。

## 第 2 步：同步台账（1 分钟）

打开 `PROJECT-LEDGER.md`，在「§3 当前轮次快照」里填两处：

| 项 | 值 |
|---|---|
| 当前轮次 | `ROUND-20261025-demo` |
| 当前权威活动卡 | `Governance/Active/ROUND-20261025-demo.md` |

为什么填两处：台账是给人看的索引，卡是干活的地方。门禁会检查它们说的是不是同一件事。

## 第 3 步：跑门禁，看它怎么判（1 分钟）

```powershell
pwsh -NoProfile -File tools/verify-governance.ps1 -ActivityCard "Governance\Active\ROUND-20261025-demo.md"
```

**预期：全绿**（8 项 PASS）。

然后做一次**判别力测试**——把卡里的「唯一下一步」清空，再跑一次：

**预期：红一项**，文案是：

```
[FAIL] 活动卡续接状态必填字段
       实际: 空/缺: 唯一下一步
       修复: 在活动卡「续接状态」表填写；空值视为未开卡
```

这一步很重要：**它证明门禁不是摆设**。如果清空了还全绿，说明判据是哑的，整套东西不可信。测完把值填回去。

## 第 4 步：接上提交门禁（2 分钟，可选但推荐）

```powershell
New-Item -ItemType Directory .git\hooks -Force | Out-Null
Copy-Item tools\git-hooks\pre-commit .git\hooks\pre-commit -Force
```

之后每次 `git commit` 都会先跑一次治理自检，不过就拦住提交。

> 没有机制，门禁就只是文档。这一步让「记得跑」变成「跑不了」。

## 第 5 步：干一点真活（10 分钟）

挑你项目里一个**真实的小问题**（一个输出不对的命令、一处文案错误、一个边界没处理）。按这个顺序：

1. 在卡的「RC-01 根因卡」里写**两条互斥假设**（可能是什么原因 A？可能是什么原因 B？），各写一句「如果它是真的，我会看到什么」。
2. 只做一个能区分 A 和 B 的**最小观测**（跑一次命令、看一行日志）。别急着改代码。
3. 证据到手后，在「R0」段写一句「第一处错误决策是什么」。
4. 改那一处。跑你项目原有的测试或命令验证。
5. 在「R2」表里填一行：场景、预期、不能发生、实际结果。

做完你会发现：**大部分时间花在第 1 步的假设上，而不是改代码**。这就是这套东西的全部价值。

## 第 6 步：收口（2 分钟）

```powershell
pwsh -NoProfile -File tools/verify-governance.ps1 -ActivityCard "Governance\Active\ROUND-20261025-demo.md"
```

在「收尾与归档」段写：验收结论、未决项、下一步。然后把卡移到 `Governance/Archive-ReadOnly/`，台账里留一行索引。

## 常见卡点（实测遇到过的）

| 你看到的 | 原因 | 处理 |
|---|---|---|
| `无法加载文件 … 未数字签名` | PowerShell 执行策略 | `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass` |
| 门禁报「契约文件齐全」缺文件 | 只复制了部分模板 | 再跑一次 `init-project.ps1`（已存在的会跳过） |
| 门禁报「台账与活动卡当前轮次一致」失败 | 两处填的不一样（含反引号、空格差异） | 统一成同一个值；反引号不影响判定 |
| `git commit` 被 hook 拦住 | 治理自检没通过 | 按红字修；确需跳过用 `git commit --no-verify`，随后补跑 |
| 文件被 git 警告会转 CRLF | 仓库没 `.gitattributes` | 模板已带；若你删了，加回 `* text=auto eol=lf` |

## 做完之后

- 想走完整的 Bug 流程：读 `skills/batch-sop/SKILL.md`（操作步骤）和 `skills/batch-card/SKILL.md`（填卡纪律）。
- 想理解为什么这么设计：读 `BATCH-REPAIR-SOP.md` 的「拷问门」一节。
- 觉得太重：直接删掉 `AGENTS.md` 里你不认同的条款——它是给你改的，不是圣旨。
