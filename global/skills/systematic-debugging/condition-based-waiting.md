# 基于条件的等待

## 概述

flaky 测试常用拍脑袋的延时猜时机，制造竞态：快机器上过、负载或 CI 下挂。

**核心原则：** 等你在意的真实条件，而不是猜它要多久。

## 何时使用

```dot
digraph when_to_use {
    "测试用了 setTimeout/sleep？" [shape=diamond];
    "测的是时序行为本身？" [shape=diamond];
    "写明为什么需要超时" [shape=box];
    "用基于条件的等待" [shape=box];

    "测试用了 setTimeout/sleep？" -> "测的是时序行为本身？" [label="是"];
    "测的是时序行为本身？" -> "写明为什么需要超时" [label="是"];
    "测的是时序行为本身？" -> "用基于条件的等待" [label="否"];
}
```

**适用：**

- 测试有拍脑袋延时（`setTimeout`、`sleep`、`time.sleep()`）
- 测试 flaky（有时过、负载下挂）
- 并行跑时超时
- 等异步操作完成

**不适用：**

- 测的就是时序行为（防抖、节流间隔）
- 用拍脑袋超时就必须写明为什么

## 核心模式

```typescript
// ❌ 之前：猜时机
await new Promise(r => setTimeout(r, 50));
const result = getResult();
expect(result).toBeDefined();

// ✅ 之后：等条件
await waitFor(() => getResult() !== undefined);
const result = getResult();
expect(result).toBeDefined();
```

## 常用模式

| 场景 | 模式 |
|---|---|
| 等事件 | `waitFor(() => events.find(e => e.type === 'DONE'))` |
| 等状态 | `waitFor(() => machine.state === 'ready')` |
| 等数量 | `waitFor(() => items.length >= 5)` |
| 等文件 | `waitFor(() => fs.existsSync(path))` |
| 复杂条件 | `waitFor(() => obj.ready && obj.value > 10)` |

## 实现

通用轮询函数：

```typescript
async function waitFor<T>(
  condition: () => T | undefined | null | false,
  description: string,
  timeoutMs = 5000
): Promise<T> {
  const startTime = Date.now();

  while (true) {
    const result = condition();
    if (result) return result;

    if (Date.now() - startTime > timeoutMs) {
      throw new Error(`Timeout waiting for ${description} after ${timeoutMs}ms`);
    }

    await new Promise(r => setTimeout(r, 10)); // 每 10ms 轮询一次
  }
}
```

本目录 `condition-based-waiting-example.ts` 有来自真实调试会话的完整实现，含领域助手（`waitForEvent`、`waitForEventCount`、`waitForEventMatch`）。

## 常见错误

**❌ 轮询过快：** `setTimeout(check, 1)` —— 浪费 CPU
**✅ 修复：** 每 10ms 轮询

**❌ 没有超时：** 条件永不满足就死循环
**✅ 修复：** 永远带超时与清晰报错

**❌ 陈旧数据：** 循环前缓存了状态
**✅ 修复：** 在循环内调 getter 取新值

## 拍脑袋超时何时正确

```typescript
// 工具每 100ms tick 一次——需要 2 个 tick 验证部分输出
await waitForEvent(manager, 'TOOL_STARTED'); // 先等条件
await new Promise(r => setTimeout(r, 200));   // 再等时序行为
// 200ms = 100ms 间隔的 2 个 tick——已记录并说明理由
```

**要求：**

1. 先等触发条件
2. 基于已知时序（不是猜）
3. 注释写明为什么

## 真实效果

来自一次调试（2025-10-03）：

- 修了 3 个文件的 15 个 flaky 测试
- 通过率：60% → 100%
- 执行时间：快 40%
- 不再有竞态
