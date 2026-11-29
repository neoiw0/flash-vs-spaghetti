# FLASH 攻占屎山 · 文件清单、来源与改动说明

> 版本：v1.2.1（2026-11-29）
> 用途：让你知道每个文件从哪来、改了什么、哪些是原样搬运、哪些是重写。
> 本版重点：**写清全局层与项目层的安装边界（全局一次、每个项目各一次），并让 MIT/第三方许可声明随技能副本落盘**；v1.2 的“影响三问 → 拷问门 → 子代理当提问者 → 逐轮拷问到前沿为空”保持不变。

## 1. 两层安装结构（另加可选与示例）

| 层 | 目录 | 装到哪 | 频率 |
|---|---|---|---|
| 全局 | `global/` | `~/.dsh/` | 每台机器一次（升级时重跑） |
| 项目模板 | `templates/project/` | 你的仓库根 | **每个项目各一次** |
| 可选 | `optional/` | 追加进 `~/.dsh/AGENTS.md` | 按需 |
| 实例 | `samples/example/` | 不装，只读 | 否 |

## 2. 来源与改动对照

### 2.1 全局层

| 本包文件 | 来源 | 改动 |
|---|---|---|
| `global/AGENTS.md` | 源项目 `~/.dsh/AGENTS.md` | 重写通用版：删除本机专属段（会话索引、备份推送路径、本机插件补丁说明）；昵称改为 `{{USER_NICKNAME}}`；新增“三问必须接入拷问门”“子代理当提问者逐轮拷问主线程”“前沿为空才过门”“子代理失败即门禁失败”；维护命令改为通用路径 |
| `global/skills/*`（12 个） | 源项目 `~/.dsh/skills/` 同名目录 | 复制后逐项清洗：删除真实项目名、真实用户路径、本机插件/工具名与实例排障记录；`grill-gate`、`verification-before-completion` 按 v1.2.1 规则重写；新增 `unattended-mode` 并通用化 |
| `global/skills/LICENSE`、`global/skills/THIRD-PARTY-NOTICES.md` | 包根同名文件 | 同内容副本；安装时随技能树复制到 `~/.dsh/skills/`，保证安装后的技能副本自带 MIT 与第三方声明 |
| `global/skills/_harness-policy/AGENTS.md` | 同上，`AGENTS.md` 的纯净镜像 | 与 `global/AGENTS.md` 逐字节一致（安装脚本会校验） |
| `global/skills/_harness-policy/README.md` | 源项目同名文件 | 删除本机备份盘与解释器路径；保留恢复机制、行尾锁定与提交纪律 |

**未搬运的 3 个源技能**（及原因）：

| 技能 | 为什么不搬 |
|---|---|
| 本机插件补丁维护技能 | 只对源机器的第三方插件补丁有意义，换机器不适用 |
| 旧版压缩保留补丁技能 | 只对特定旧版 harness 的回退安装需要；新版已内置等效机制 |
| 会话 token 审计技能 | 全文依赖源机器路径、索引脚本与解释器；需要时参照 `optional/session-index.md` 自行搭 |

### 2.2 项目层

| 本包文件 | 来源 | 改动 |
|---|---|---|
| `templates/project/AGENTS.md` | 源项目根 `AGENTS.md` | 重写通用版：删除领域专属术语、平台专属门禁和不可迁移规则；保留全部通用原则；新增「连带影响扫描与拷问门」整节，明确子代理当提问者、逐轮拷问、前沿为空、失败即未完成；`{{PROJECT_NAME}}` 占位 |
| `templates/project/REQUIREMENT-ROUTER.md` | 源同名文件 | 六轴/5 路/升档结构与裁决逻辑保留；外部依赖清单改为「项目登记的外部依赖」；删除具体脚本名与项目专属判据 |
| `templates/project/PROJECT-LEDGER.md` | 源台账 | 新建模板：只保留结构（Case 索引、反证计数、当前轮次快照、用户门禁、归档索引），不搬运长期累积内容 |
| `templates/project/BATCH-REPAIR-SOP.md` | 源批次 SOP | 重写流程外壳：保留阶段门禁、治理条款准入、研究轮、诊断卫生、停止条件；新增「连带影响扫描（完成前强制）」与「子代理当提问者逐轮拷问主线程」；删除项目专属门禁名与脚本锚点 |
| `templates/project/BATCH-TEMPLATE.md` | 源卡模板 | 重写卡模板：保留续接状态、类别队列、Case 表、竞争解释表、影响矩阵、生命周期、调用链、R0/R1/R2、连带影响扫描、前后置拷问门；新增「拷问轮次记录（子代理问 → 主线程答 → 子代理裁决）」；删除项目专属生成器整节 |
| `templates/project/GOVERNANCE-SKILLS-MAP.md` | 源同名文件 | 映射结构保留；通用技能清单更新为 12 个；子项目表改为空白待填 |
| `templates/project/TESTING.md` | 源 `TESTING.md` | 新建模板：保留「自动测试能力清单 + 回归矩阵 + 人工步骤 + 维护纪律」结构；删除全部项目专属场景 |
| `templates/project/LOCAL-ENVIRONMENT.md` | 源同名文件 | 新建模板：保留「主机/工具链/路径/可重复命令/限制」结构；真实路径全部删除 |
| `templates/project/LOCAL-PITFALLS.md` | 源同名文件 | 新建模板：保留「现象/触发/根因/正确做法/机器判定」列与「文字提醒不是防线」纪律；不搬运任何具体坑 |
| `templates/project/docs/architecture/INDEX.md` | 源索引 + 机制图 | 新建模板：域索引、结论速查、版本戳规则、四步读法 |
| `templates/project/docs/design/ASSUMPTIONS.md` | 源同名文件 | 结构保留，示例清空 |
| `templates/project/skills/*`（9 个技能 + 1 份范文） | 源项目 `skills/` | 逐个通用化改写：方法论、步骤、判据、失败模式保留；项目名词、脚本名、路径替换为通用说法。`grill-gate` 相关写法统一改为“子代理当提问者、逐轮拷问主线程、前沿为空才过门” |
| `templates/project/skills/LICENSE`、`templates/project/skills/THIRD-PARTY-NOTICES.md` | 包根同名文件 | 同内容副本；项目初始化时随 `skills/` 落盘，避免项目技能被单独复制时丢失许可声明 |
| `templates/project/tools/verify-governance.ps1` | 源项目门禁脚本的极小集合 | 只查契约文件、占位符、本机路径、卡必填字段、状态词表、技能格式、技能许可声明、台账一致；不依赖源项目模块 |
| `templates/project/tools/git-hooks/pre-commit` | 新增 | 提供可选的提交前治理自检脚本；**不自动写入 `.git/hooks`**，按 `docs/ONBOARDING-20MIN.md` 第 4 步手动安装；找不到 `pwsh` 时默认失败关闭（`exit 1`），仅 `GOVERNANCE_ALLOW_NO_PWSH=1` 可显式跳过 |

### 2.3 脚本与自检

| 脚本 | 作用 | 本版测试要求 |
|---|---|---|
| `install.ps1` | 备份并安装全局策略、12 个技能与技能声明；安装前校验包源清单；支持升级清理、相对 Target、失败回滚、符号链接/联接点拒绝 | 空目录/已有资产/连续两次安装、退休技能、锁文件失败回滚、dry-run 零写入、昵称替换、副本一致性、源文件篡改/未登记文件拒绝、技能声明随行、reparse point 拒绝 |
| `verify.ps1` | 安装后自检（包源清单、策略条款、技能 frontmatter、安装树双向一致、技能声明、标记/退役技能、副本一致、UTF-8/LF、路径残留、淘汰措辞）；入口统一规范化 Target 路径 | 通过路径全绿；缺文件、多余旧文件、退役技能、手动模式缺标记、包源篡改、破坏副本或写入旧措辞均报红；8.3 短路径与长路径结果一致 |
| `uninstall.ps1` | 按安装标记与哈希判定归属；动态处理标记中记录的技能与技能声明；`-RestoreBackup` 恢复首次安装前对象与退休技能原始资产；备份路径限制在 Target 内，先复制后替换 | 有/无备份、无标记、用户改动、连续两次安装、退休技能、干净机器、marker 越界路径、恢复失败保留临时副本均有实测 |
| `init-project.ps1` | 校验包源清单后，把项目模板铺到仓库并替换占位符；`-Force` 覆盖前逐文件备份；拒绝把包自身/其子目录或含符号链接/联接点的目标作为落点 | 复制文件、占位符替换、跳过已存在、覆盖备份、hook 不自动启用、项目声明随行、目标越界拒绝、reparse point 拒绝 |
| `templates/project/tools/verify-governance.ps1` | 项目治理自检 | 占位符未替换→FAIL；建卡后字段/词表/台账一致→PASS |

### 2.4 可选与示例

| 文件 | 说明 |
|---|---|
| `optional/session-index.md` | 跨会话索引的通用化版本：只给结构与纪律，路径留空 |
| `optional/offsite-backup.md` | 把技能仓推到本机之外的通用化版本：给命令模板与恢复演练 |
| `samples/example/*` | **合成示例**，全部为假占位；展示活动卡与拷问门 Q/A 的形状，不含任何真实项目信息 |
| `VERIFICATION-REPORT.md` | 实际测试环境、验证场景、支持范围与“自检不能证明什么”的边界 |
| `SANITIZATION-REPORT.md` | 全线脱敏扫描方法、结果汇总、合成示例声明与保留占位 |
| `HOST-ACCEPTANCE.md` | 宿主侧验收协议：同一子代理、至少两轮 Q/A、`path:line` 证据、`前沿状态：空 + 理由` |

## 3. 已知取舍（诚实清单）

1. **不含源项目的完整门禁体系。** 它们依赖源项目的契约模块、生成器和固定字段，硬移植会天天报错。本包只给最小自检。
2. **不含源项目的知识库。** 机制图谱、链图与结论索引是项目私有知识，不是方法论。
3. **项目技能是“改写”不是“逐字搬运”。** 改写时优先保留判据与失败模式，牺牲了部分原文细节。
4. **全局策略是“清洗版”不是“原版”。** 本机专属段删除或移入 `optional/`；需要时自己追加。
5. **拷问门是强制外部提问者。** 目标环境必须支持子代理；子代理不可用时本包选择“未完成”，不提供主线程自问降级。这是 v1.2.1 的硬边界，不是缺陷。
6. **未包含任何第三方依赖。** 没有 npm 包、没有 Python 库、没有二进制。PowerShell 7 是唯一运行前提（仅脚本需要，治理文件本身纯文本）。

## 4. 自检命令

```powershell
# 包完整性 + 全局安装健康度
pwsh -NoProfile -File verify.ps1

# 项目治理健康度（在项目根）
pwsh -NoProfile -File tools/verify-governance.ps1
```

## 5. 文件清单

见 `MANIFEST-FILES.txt`（逐文件路径、行数、字节数、SHA-256）。

