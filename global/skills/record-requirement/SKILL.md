---
name: record-requirement
description: "记录/列出/更新/关闭本地产品需求（docs/requirements/）；缺陷走缺陷流程、设计规格用 brainstorming、任务卡用 task-breakdown。"
argument-hint: "<标题 | REQ-id | list>"
---

# 记录需求

把产品需求记成本项目的 markdown 文件。落盘即完成；不要开始实现。

## Store

- Root: `git rev-parse --show-toplevel`；不在仓库里则用当前工作目录。用户指定路径则覆盖。
- **项目治理优先：** 项目已有权威需求/缺陷存储（活动卡、BUG-LEDGER 等治理体系）时，写入该存储并遵守其格式，**不得另建 docs/requirements 第二存储**；本技能只借「落盘即止」纪律。
- Dir: `<root>/docs/requirements/`
- File: `REQ-NNN.md`（三位编号）。编号从该目录现有 frontmatter `id` / 文件名取 max+1，没有则从 `001` 起。
- 不要另写索引。列表时扫描该目录的 `REQ-*.md`。

## Card

```markdown
---
id: REQ-001
status: open
priority: p2
created: YYYY-MM-DD
updated: YYYY-MM-DD
---

# <一句话标题>

## Why

<为什么做。用户没说就整节省略。>

## Acceptance

- [ ] <可客观验证的一条>
```

Frontmatter:

- 必填：`id` `status` `created` `updated`
- `status`：`open` | `in_progress` | `done` | `cancelled`
- `priority`：用户说了才写，词表 `p0` `p1` `p2` `p3`
- 可选 `related`：其它 `REQ-` / `BUG-` id（YAML 列表）

禁止写 TBD、TODO、稍后补、适当处理。缺的字段省略，不要编。

## Gates

1. 用户说的是缺陷、崩溃、错误现象、复现步骤 → 转缺陷流程（如项目缺陷账本/BUG-LEDGER）。
2. 落盘后不要写代码，不要拆实现任务卡。用户另外要求实现时再停用本技能。
3. 新建前在目标目录按标题关键词查重。疑似重复先报，不默默再建。
4. 写完必须再读回文件，核对 `id` / 标题 / `status` 后才能声称已记录。

## Actions

**Create**

1. 解析 root，目录不存在就随文件创建。
2. 查重。
3. 分配下一个 `REQ-NNN`。
4. 标题写用户能识别的结果，不写实现方案。
5. 验收能写就写；写不出就省略 `## Acceptance`，仍可落盘。
6. 写入并读回。回报：`REQ-NNN` + 标题 + 路径。

一次多条：每条一个文件，各自查重、各自编号。

**List** — 默认只列 `open` 和 `in_progress`。用户要全部再含 `done` / `cancelled`。
每行：`id  status  priority  title`

**Show** — 读对应文件，给出路径和正文要点。

**Update** — 改 frontmatter 和相关节，`updated` 设为今天。状态变更在文末：

```markdown
## Log

- YYYY-MM-DD: open → done — <原因>
```

## Stop

本技能交付物是文件。报完路径后停止。
