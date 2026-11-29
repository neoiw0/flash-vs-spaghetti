# GOVERNANCE-SKILLS-MAP.md（治理文件 → 技能映射）

本文件是治理分层后的**唯一索引**。技能分两层：

| 层 | 位置 | 内容 | 版本与恢复 |
|---|---|---|---|
| harness 级（本机全局） | `~/.dsh/skills` | 通用工程方法论（12 个），服务本机所有编程项目 | 目录内建议建 git 仓；DSH 升级清空后从仓恢复 |
| 项目级（本仓库） | 仓库 `skills/` | 本项目专属技能，随仓库 git 走 | 仓库提交 |

读取顺序：先读根 `AGENTS.md` 定门禁 → `REQUIREMENT-ROUTER.md` 裁决 → 本表找操作技能。harness 技能由 DSH 技能目录自动装载；项目专属技能按本表路径直接读文件。

## 路由总览（REQUIREMENT-ROUTER 裁决后）

| 裁决 | 落点技能 | 治理权威 |
|---|---|---|
| Direct | 无技能（直接改+验证+活动卡记豁免理由） | `AGENTS.md` / 活动卡 |
| Lite | `skills/requirement-card-lite/SKILL.md` | `REQUIREMENT-ROUTER.md` §4 |
| Standard | `skills/requirement-card-standard/SKILL.md` | `REQUIREMENT-ROUTER.md` §4 |
| Full | `skills/ai-dev-workflow/SKILL.md`（Gate1 目标批准 + Gate2 实施计划批准） | `REQUIREMENT-ROUTER.md` §4 |
| Discovery | `skills/requirement-card-discovery/SKILL.md`（只澄清不写码） | `REQUIREMENT-ROUTER.md` §4 |
| Bug（0/1/2/3+ 反证） | `skills/batch-sop/SKILL.md` + 卡填写 `skills/batch-card/SKILL.md` + 取证默认读 `skills/diagnostic-hygiene/SKILL.md` | `AGENTS.md` / `BATCH-REPAIR-SOP.md` 外壳 |
| 研究调研/取证（不改生产行为） | 操作步骤 `skills/research-round/SKILL.md` ＋ 卡填写沿用 `skills/batch-card/SKILL.md` | `REQUIREMENT-ROUTER.md` §2「研究调研」＋ `BATCH-REPAIR-SOP.md`「研究/取证轮」＋ `docs/architecture/INDEX.md`（结论落点） |
| 查机制 / 读调用链（任何轮次通用） | **两图先行** `skills/map-first/SKILL.md`（读法＋触发＋回执＋动图同轮升戳） | 根 `AGENTS.md` 读取边界表两行（架构索引／调用链图）＋ `BATCH-REPAIR-SOP.md`「调用链/机制图的维护边界」 |

## 治理文件 → 技能映射

| 治理文件 | 保留职责 | 已拆出的「怎么做」 |
|---|---|---|
| `AGENTS.md` | 原则、门禁、停止条件、反证阈值、消费标识、单类别修改锁 | 不拆（根规则唯一权威） |
| `BATCH-REPAIR-SOP.md` | 流程外壳、阶段门禁与停止条件、治理文件维护触发表、专项轮判定与收口判据 | `skills/batch-sop/SKILL.md`（全部操作步骤） |
| `BATCH-TEMPLATE.md` | 活动卡字段与表格结构定义（含门禁必填行） | `skills/batch-card/SKILL.md`（填写纪律）＋ `EXEMPLAR.md`（整卡范文） |
| `REQUIREMENT-ROUTER.md` | 六轴、5 路、bug 证据轴、升档、停止条件 | 四张需求卡 + `ai-dev-workflow` |
| `docs/architecture/INDEX.md` | 机制/架构结论缓存（速查；权威让位=代码/契约） | 取证下钻入口（`skills/batch-sop` §2 首条）＋ 后置拷问门第 1 问（增量与维护） |
| `docs/architecture/chain-maps/<域>.md` | 行为域调用链导航图（入口＋hop＋证据锚点） | `skills/map-first/SKILL.md`（读法＋维护）＋ `skills/batch-card`（链图引用制） |

## 项目专属技能清单

| 技能 | 职责 |
|---|---|
| `skills/requirement-card-lite/SKILL.md` | Lite 路由：范围/方案/验证三字段卡 |
| `skills/requirement-card-standard/SKILL.md` | Standard 路由：四块卡 + 控制元数据与覆盖率矩阵 |
| `skills/requirement-card-discovery/SKILL.md` | Discovery 路由：事实优先访谈，只澄清不写码 |
| `skills/ai-dev-workflow/SKILL.md` | Full 路由：Intake→Gate1→计划→覆盖率验证→Gate2→门禁执行 |
| `skills/batch-sop/SKILL.md` | Bug 路线全部操作步骤（收集粗分→取证→R0-R2→构建部署→集中测试） |
| `skills/batch-card/SKILL.md` | 活动卡填写纪律（时机/豁免/证据锚点） |
| `skills/batch-card/EXEMPLAR.md` | 整卡范文（形状基准） |
| `skills/research-round/SKILL.md` | 研究轮：开轮四件套、检索仪式、两门、收口 |
| `skills/diagnostic-hygiene/SKILL.md` | 诊断卫生：探针三要素与假设溯源 |
| `skills/map-first/SKILL.md` | 两图先行：架构索引与调用链图的读法、回执与维护 |

## harness 级通用技能（`~/.dsh/skills`，不在本仓库）

`brainstorming`（写码前先出设计）、`grill-gate`（拷问门：子代理当提问者逐轮拷问主线程，直到前沿为空）、`grilling`（向用户提问的规范）、`read-project-index`（先读索引层）、`receiving-code-review`（收到评审先评估）、`record-requirement`（记录需求）、`systematic-debugging`（先根因）、`task-breakdown`（拆任务卡）、`test-driven-development`（先写失败测试）、`unattended-mode`（无人值守推进与收工交接）、`verification-before-completion`（完成前验证＋三问接入拷问门）、`write-docs-zh`（中文文档）。

## 子项目治理覆盖

同一工作区内的独立可构建组件，各自有独立台账与活动卡：

| 子项目 | 权威台账 | 权威活动卡 | 构建/发布入口 |
|---|---|---|---|
| （填写） | `<子项目>/PROJECT-LEDGER.md` | `Governance/Active/ROUND-*-<子项目>-*` | （填写） |

