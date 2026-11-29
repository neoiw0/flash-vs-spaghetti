---
name: test-driven-development
description: "先写失败的测试再写生产代码；实现功能或修复 bug、动实现代码之前使用。"
---

# 测试驱动开发（TDD）

先写测试。看着它失败。写最小代码让它通过。

**核心原则：** 没看着测试失败，就不知道它测的是不是对的东西。

**违反规则的字面要求，就是违反规则的精神。**

## 何时使用

**总是：**

- 新功能
- Bug 修复
- 重构
- 行为变更

**例外（先问用户）：**

- 一次性原型
- 生成代码
- 配置文件

想到"就这一次跳过 TDD"？停下。那是找借口。

## 铁律

```
没有先失败的测试，就没有生产代码
```

先写了代码？删掉重来。

**没有例外：**

- 不要留作"参考"
- 不要"边写测试边改它"
- 不要看它
- 删就是删

从测试开始重新实现。没商量。

## 红-绿-重构

```dot
digraph tdd_cycle {
    rankdir=LR;
    red [label="RED\n写失败测试", shape=box, style=filled, fillcolor="#ffcccc"];
    verify_red [label="确认失败\n原因正确", shape=diamond];
    green [label="GREEN\n最小实现", shape=box, style=filled, fillcolor="#ccffcc"];
    verify_green [label="确认通过\n全绿", shape=diamond];
    refactor [label="REFACTOR\n清理", shape=box, style=filled, fillcolor="#ccccff"];
    next [label="下一项", shape=ellipse];

    red -> verify_red;
    verify_red -> green [label="对"];
    verify_red -> red [label="失败\n原因不对"];
    green -> verify_green;
    verify_green -> refactor [label="对"];
    verify_green -> green [label="不对"];
    refactor -> verify_green [label="保持\n全绿"];
    verify_green -> next;
    next -> red;
}
```

### RED — 写失败测试

写一个最小测试，展示应当发生什么。

<Good>
```typescript
test('retries failed operations 3 times', async () => {
  let attempts = 0;
  const operation = () => {
    attempts++;
    if (attempts < 3) throw new Error('fail');
    return 'success';
  };

  const result = await retryOperation(operation);

  expect(result).toBe('success');
  expect(attempts).toBe(3);
});
```
名字清楚、测真实行为、只测一件事
</Good>

<Bad>
```typescript
test('retry works', async () => {
  const mock = jest.fn()
    .mockRejectedValueOnce(new Error())
    .mockRejectedValueOnce(new Error())
    .mockResolvedValueOnce('success');
  await retryOperation(mock);
  expect(mock).toHaveBeenCalledTimes(3);
});
```
名字含糊、测的是 mock 不是代码
</Bad>

**要求：**

- 一个行为
- 名字清楚
- 真实代码（能不用 mock 就不用）

### 确认 RED — 看着它失败

**强制。绝不跳过。**

用项目真实的测试命令跑这个测试文件。确认：

- 测试失败（不是报错）
- 失败信息符合预期
- 是因为功能缺失失败（不是拼写错误）

**测试直接通过？** 你在测既有行为。改测试。

**测试报错？** 修掉错误，重跑，直到它以预期方式失败。

### GREEN — 最小实现

写让测试通过的最简单代码。

<Good>
```typescript
async function retryOperation<T>(fn: () => Promise<T>): Promise<T> {
  for (let i = 0; i < 3; i++) {
    try {
      return await fn();
    } catch (e) {
      if (i === 2) throw e;
    }
  }
  throw new Error('unreachable');
}
```
够通过就行
</Good>

<Bad>
```typescript
async function retryOperation<T>(
  fn: () => Promise<T>,
  options?: {
    maxRetries?: number;
    backoff?: 'linear' | 'exponential';
    onRetry?: (attempt: number) => void;
  }
): Promise<T> {
  // YAGNI
}
```
过度设计
</Bad>

不加功能、不顺手重构、不"顺手改进"超出测试范围的东西。

### 确认 GREEN — 看着它通过

**强制。** 重跑同一个测试命令。确认：

- 测试通过
- 其它测试仍通过
- 输出干净（无错误、无警告）

**测试失败？** 修代码，不是改测试。

**其它测试挂了？** 现在就修。

### REFACTOR — 清理

只在全绿之后：

- 去重复
- 改进命名
- 提取助手

保持测试全绿。不加行为。

### 循环

为下一个功能写下一个失败测试。

## 好测试

| 品质 | 好 | 坏 |
|---|---|---|
| **最小** | 只测一件事。名字里有 "and"？拆开。 | `test('validates email and domain and whitespace')` |
| **清楚** | 名字描述行为 | `test('test1')` |
| **表达意图** | 展示想要的 API | 说不清代码该做什么 |

## 常见借口

| 借口 | 现实 |
|---|---|
| "太简单不用测" | 简单代码也会坏。测试只要 30 秒。 |
| "我之后补测试" | 直接通过的测试证明不了任何东西。 |
| "后补测试一样" | 后补测试回答"它做什么？"；先写测试回答"它该做什么？" |
| "已经手工测过" | 临时手测 ≠ 系统测试。无记录、不能重跑。 |
| "删掉 X 小时浪费" | 沉没成本谬误。留着未验证代码才是债。 |
| "留作参考，测试照写" | 你会照着改它。那就是后补测试。删就是删。 |
| "需要先探索" | 可以。探索代码扔掉，从 TDD 开始。 |
| "测试难写 = 设计不清" | 听测试的。难测 = 难用。 |
| "TDD 拖慢我" | TDD 比调试快。务实 = 测试先行。 |
| "手工测更快" | 手测证不了边界情况。每次改动都得重测。 |
| "现有代码没测试" | 你正在改进它。给它补测试。 |

## 红旗 — 停下重来

- 先写代码再写测试
- 实现之后补测试
- 测试一跑就过
- 说不清测试为什么失败
- "以后再加"测试
- 找借口"就这一次"
- "我已经手工测过了"
- "后补测试一样"
- "重精神不重形式"
- "留作参考"或"照着现有代码改"
- "都花 X 小时了，删了浪费"
- "TDD 太教条，我要务实"
- "这次不一样，因为……"

**以上全部 = 删代码，用 TDD 重来。**

## 示例：修 Bug

**Bug：** 空 email 被接受

**RED**

```typescript
test('rejects empty email', async () => {
  const result = await submitForm({ email: '' });
  expect(result.error).toBe('Email required');
});
```

**确认 RED**

```
FAIL: expected 'Email required', got undefined
```

**GREEN**

```typescript
function submitForm(data: FormData) {
  if (!data.email?.trim()) {
    return { error: 'Email required' };
  }
  // ...
}
```

**确认 GREEN** — 测试命令退出码 0。

**REFACTOR**

多个字段需要校验时提取校验函数。

## 完成核对清单

宣称工作完成前（同时遵循 `verification-before-completion`）：

- [ ] 每个新函数/方法有测试
- [ ] 实现前看着每个测试失败
- [ ] 每个测试因预期原因失败（功能缺失，不是拼写错）
- [ ] 写了让每个测试通过的最小代码
- [ ] 所有测试通过
- [ ] 输出干净（无错误、无警告）
- [ ] 测试跑真实代码（能不用 mock 就不用）
- [ ] 覆盖边界与错误路径

有框没打勾？你跳过了 TDD。重来。

## 卡住时

| 问题 | 解法 |
|---|---|
| 不知道怎么测 | 先写期望的 API。先写断言。问用户。 |
| 测试太复杂 | 设计太复杂。简化接口。 |
| 什么都得 mock | 耦合太重。用依赖注入。 |
| 测试准备巨大 | 提取助手。还复杂？简化设计。 |

## 调试集成

发现 bug？先写复现它的失败测试，走 TDD 循环。测试证明修复、防回归。

先根因后修复是 `systematic-debugging`；本技能管"失败测试→修复"的循环。

## 测试反模式

加 mock 或测试工具前，读 [testing-anti-patterns.md](testing-anti-patterns.md)，避免常见坑：

- 测 mock 行为而不是真实行为
- 给生产类加只供测试用的方法
- 没弄懂依赖就 mock

## 最终规则

```
生产代码 → 先有测试，且测试先失败过
否则 → 不是 TDD
```

未经用户许可，没有例外。

## 项目治理边界（harness 级通用）

- **仅纯逻辑岛适用：** 有现成测试入口、可静态证明的小块逻辑。没有确定性测试框架入口的运行时行为修改（框架接缝、持久化状态、UI 流等），遵循项目的自动化验收决定与豁免条款，不强行 TDD。
- **验收与豁免以项目治理为准：** 项目治理规定静态契约验证、统一验收或豁免时，按其执行；本技能不复制项目门禁值。
- 冲突时项目治理优先。

