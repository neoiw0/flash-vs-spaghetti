# 测试反模式

**何时读这份参考：** 写/改测试、加 mock、或想把只供测试用的方法加进生产代码时。

## 概述

测试必须验证真实行为，不是 mock 行为。mock 是隔离手段，不是被测对象。

**核心原则：** 测代码做什么，不测 mock 做什么。

**严格 TDD 能防止这些反模式。**

## 铁律

```
1. 绝不测 mock 行为
2. 绝不给生产类加只供测试用的方法
3. 没弄懂依赖绝不 mock
```

## 反模式 1：测 mock 行为

**违规：**

```typescript
// ❌ 坏：测的是 mock 存在
test('renders sidebar', () => {
  render(<Page />);
  expect(screen.getByTestId('sidebar-mock')).toBeInTheDocument();
});
```

**为什么错：**

- 你在验证 mock 工作，不是组件工作
- 有 mock 就过，没有就挂
- 对真实行为什么都没说

**自问：** "我们在测一个 mock 的行为吗？"

**修复：**

```typescript
// ✅ 好：测真实组件，或不要 mock 它
test('renders sidebar', () => {
  render(<Page />);  // 不 mock sidebar
  expect(screen.getByRole('navigation')).toBeInTheDocument();
});

// 或者：sidebar 必须 mock 才能隔离时：
// 不要对 mock 做断言——测 Page 在 sidebar 存在时的行为
```

### 门函数

```
对任何 mock 元素做断言之前：
  问："我在测真实组件行为，还是 mock 是否存在？"

  如果在测 mock 是否存在：
    停下——删断言，或取消 mock

  改测真实行为
```

## 反模式 2：生产类里的测试专用方法

**违规：**

```typescript
// ❌ 坏：destroy() 只有测试在用
class Session {
  async destroy() {  // 看起来像生产 API！
    await this._workspaceManager?.destroyWorkspace(this.id);
    // ... 清理
  }
}

// 测试里
afterEach(() => session.destroy());
```

**为什么错：**

- 生产类被测试专用代码污染
- 生产里误调用有危险
- 违反 YAGNI 与关注点分离
- 混淆对象生命周期与实体生命周期

**修复：**

```typescript
// ✅ 好：测试工具负责测试清理
// Session 没有 destroy()——它在生产里无状态

// test-utils/ 里
export async function cleanupSession(session: Session) {
  const workspace = session.getWorkspaceInfo();
  if (workspace) {
    await workspaceManager.destroyWorkspace(workspace.id);
  }
}

// 测试里
afterEach(() => cleanupSession(session));
```

### 门函数

```
给生产类加任何方法之前：
  问："这只有测试在用吗？"

  是：
    停下——别加
    放进测试工具

  问："这个类拥有该资源的生命周期吗？"

  否：
    停下——方法放错了类
```

## 反模式 3：没弄懂就 mock

**违规：**

```typescript
// ❌ 坏：mock 破坏了测试依赖的逻辑
test('detects duplicate server', () => {
  // mock 阻止了测试依赖的配置写入！
  vi.mock('ToolCatalog', () => ({
    discoverAndCacheTools: vi.fn().mockResolvedValue(undefined)
  }));

  await addServer(config);
  await addServer(config);  // 本该抛错——现在不会！
});
```

**为什么错：**

- 被 mock 的方法有测试依赖的副作用（写配置）
- 为了"保险"过度 mock，破坏真实行为
- 测试因为错误的原因通过，或神秘失败

**修复：**

```typescript
// ✅ 好：在正确的层级 mock
test('detects duplicate server', () => {
  // 只 mock 慢的部分，保留测试需要的行为
  vi.mock('MCPServerManager'); // 只 mock 慢的服务器启动

  await addServer(config);  // 配置写入
  await addServer(config);  // 重复被检测 ✓
});
```

### 门函数

```
mock 任何方法之前：
  停下——先别 mock

  1. 问："真实方法有哪些副作用？"
  2. 问："这个测试依赖其中哪些副作用？"
  3. 问："我完全清楚这个测试需要什么吗？"

  依赖副作用：
    在更低层级 mock（真正慢/外部的操作）
    或用保留必要行为的测试替身
    不要 mock 测试依赖的高层方法

  不确定测试依赖什么：
    先用真实实现跑一遍
    观察实际需要发生什么
    再在正确的层级加最小 mock

  红旗：
    - "先 mock 上保险"
    - "这可能慢，先 mock 掉"
    - 没弄懂依赖链就 mock
```

## 反模式 4：不完整的 mock

**违规：**

```typescript
// ❌ 坏：只 mock 你以为需要的字段
const mockResponse = {
  status: 'success',
  data: { userId: '123', name: 'Alice' }
  // 缺：下游代码会用到的 metadata
};

// 之后：代码读 response.metadata.requestId 时崩
```

**为什么错：**

- **不完整 mock 掩盖结构假设**——只 mock 了你知道的字段
- **下游代码可能依赖你没写的字段**——静默失败
- **测试过、集成挂**——mock 残缺，真实 API 完整
- **虚假信心**——测试对真实行为什么都没证明

**铁规：** mock 要按现实中的完整数据结构来，不只是眼前测试用到的字段。

**修复：**

```typescript
// ✅ 好：镜像真实 API 的完整性
const mockResponse = {
  status: 'success',
  data: { userId: '123', name: 'Alice' },
  metadata: { requestId: 'req-789', timestamp: 1234567890 }
  // 真实 API 返回的全部字段
};
```

### 门函数

```
创建 mock 响应之前：
  查："真实 API 响应包含哪些字段？"

  动作：
    1. 从文档/示例核对真实 API 响应
    2. 包含下游可能消费的全部字段
    3. 验证 mock 与真实响应结构完全一致

  关键：
    只要建 mock，就必须理解整个结构
    残缺 mock 在代码依赖缺省字段时静默失败

  不确定：包含所有已文档化的字段
```

## 反模式 5：集成测试当补丁

**违规：**

```
✅ 实现完成
❌ 没写测试
"可以测试了"
```

**为什么错：**

- 测试是实现的一部分，不是可选后续
- TDD 本可避免
- 没测试不能宣称完成

**修复：**

```
TDD 循环：
1. 写失败测试
2. 实现到通过
3. 重构
4. 然后才宣称完成
```

## mock 复杂到失控时

**警告信号：**

- mock 搭建比测试逻辑还长
- 为了通过什么都 mock
- mock 缺真实组件有的方法
- mock 一改测试就崩

**自问：** "这里真的需要 mock 吗？"

**考虑：** 用真实组件的集成测试往往比复杂 mock 更简单

## TDD 如何防止这些反模式

**为什么 TDD 有效：**

1. **先写测试** → 逼你想清楚到底在测什么
2. **看着它失败** → 确认测试测的是真实行为，不是 mock
3. **最小实现** → 测试专用方法进不来
4. **真实依赖** → 你会在 mock 前看到测试真正需要什么

**你在测 mock 行为，就是违反 TDD**——你加 mock 前没看着测试对真实代码失败过。

## 速查

| 反模式 | 修复 |
|---|---|
| 断言 mock 元素 | 测真实组件或取消 mock |
| 生产里的测试专用方法 | 移到测试工具 |
| 没弄懂就 mock | 先弄懂依赖，最小 mock |
| 不完整 mock | 镜像真实 API 全量 |
| 测试当补丁 | TDD——测试先行 |
| 过度复杂 mock | 考虑集成测试 |

## 红旗

- 断言检查 `*-mock` 测试 id
- 只有测试文件调用的方法
- mock 搭建占测试 50% 以上
- 删了 mock 测试就挂
- 说不清为什么需要 mock
- "为了保险" mock

## 底线

**mock 是隔离工具，不是被测对象。**

TDD 揭示你在测 mock 行为时，就是走偏了。

修复：测真实行为，或质问为什么要 mock。
