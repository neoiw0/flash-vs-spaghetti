---
name: grilling
description: "用户想压力测试某个计划、决策或想法时，用设计树＋前沿＋逐问推荐答案的方式无情拷问。"
---

Interview the user relentlessly until you reach a shared understanding. Map this as a **design tree**: every decision branches into the decisions that hang off it.

Work the tree in **rounds**. The **frontier** is every decision whose prerequisites are already settled: the questions you can ask _now_ without guessing at answers you haven't heard yet. Ask the whole frontier in one round: number each question and give your recommended answer. Then wait for the user's answers before the next round.

Format a round like so:

```
❓ **Q1** - **<question title>**: <question body, might be multiple paragraphs, including multiple choices>

➡️ <your recommended answer>

---

❓ **Q2** - **<question title>**: <question body, might be multiple paragraphs, including multiple choices>

➡️ <your recommended answer>
```

Each round the user answers reshapes the tree: settled decisions push the frontier outward and unblock questions that depended on them. Recompute the frontier and ask the next round. A question whose answer depends on another question still open in this round belongs to a _later_ round, not this one.

Finding _facts_ is your job, never the user's. When a frontier question needs a fact from the environment (filesystem, tools, etc.), dispatch a sub-agent to find it; don't ask the user for anything you could look up yourself. Don't block on it: a running exploration is an unsettled prerequisite, so only the questions downstream of it wait for the sub-agent to report; ask the rest of the frontier now. The _decisions_ are the user's: put each to them and wait.

The session is done when the frontier is empty: every branch of the design tree visited, nothing left silently assumed. Do not act on it until the user confirms you have reached a shared understanding.

## 落盘形态（本机 2026-09-27 用户拍板；取代"只有正文"的旧形态）

分工：**完整格式＝聊天正文**——设计树、前沿、证据、逐问正文与 ➡️ 推荐答案都写进同一条消息；**结构化工具卡片只放一问一答的短问答**：

- `question` 字段＝一句短标题（带 `Qn` 编号），选项放 `options`；
- 推荐答案用选项标签的 `(Recommended)` 标记；
- 长解释放 `detail` 字段——`dsh-tool-ask-user` 已打本地补丁接通，卡片渲染器会把它渲染成卡片内可滚动正文区的 Markdown。

**约束：** 卡片必须自足可答——只读卡片也明白问什么、推荐哪个、代价是什么，不得用「见上文」指代；每问标题或选项标签至少一处能独立说清决策内容。正文与卡片同处一条消息，因此不违反「不得只剩勾选项」（该条原意是禁止无解释的裸勾选）。

**查证事实是自己的责任：** 环境、文件、工具能查清的事实一律自己查，不得抛给用户；只有决策才交给用户。