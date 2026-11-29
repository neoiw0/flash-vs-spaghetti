# 纵深防御式校验

## 概述

修由坏数据引起的 bug 时，在一处加校验觉得够了。但那一个检查可能被其它代码路径、重构或 mock 绕过。

**核心原则：** 数据经过的**每一层**都要校验。让 bug 在结构上不可能发生。

## 为什么多层

单层校验："我们修了 bug"
多层校验："我们让 bug 不可能发生"

不同层拦截不同情况：

- 入口校验拦大多数 bug
- 业务逻辑拦边界情况
- 环境守卫防上下文特定危险
- 调试日志在其它层失守时兜底

## 四层

### 第 1 层：入口校验

**目的：** 在 API 边界拒绝明显非法的输入

```typescript
function createProject(name: string, workingDirectory: string) {
  if (!workingDirectory || workingDirectory.trim() === '') {
    throw new Error('workingDirectory cannot be empty');
  }
  if (!existsSync(workingDirectory)) {
    throw new Error(`workingDirectory does not exist: ${workingDirectory}`);
  }
  if (!statSync(workingDirectory).isDirectory()) {
    throw new Error(`workingDirectory is not a directory: ${workingDirectory}`);
  }
  // ... 继续
}
```

### 第 2 层：业务逻辑校验

**目的：** 确保数据对本次操作有意义

```typescript
function initializeWorkspace(projectDir: string, sessionId: string) {
  if (!projectDir) {
    throw new Error('projectDir required for workspace initialization');
  }
  // ... 继续
}
```

### 第 3 层：环境守卫

**目的：** 在特定上下文中阻止危险操作

```typescript
async function gitInit(directory: string) {
  // 测试中：拒绝在临时目录之外 git init
  if (process.env.NODE_ENV === 'test') {
    const normalized = normalize(resolve(directory));
    const tmpDir = normalize(resolve(tmpdir()));

    if (!normalized.startsWith(tmpDir)) {
      throw new Error(
        `Refusing git init outside temp dir during tests: ${directory}`
      );
    }
  }
  // ... 继续
}
```

### 第 4 层：调试插桩

**目的：** 为取证保留上下文

```typescript
async function gitInit(directory: string) {
  const stack = new Error().stack;
  logger.debug('About to git init', {
    directory,
    cwd: process.cwd(),
    stack,
  });
  // ... 继续
}
```

## 应用模式

发现 bug 时：

1. **追溯数据流** — 坏值从哪来？在哪里被用？
2. **列出全部检查点** — 数据经过的每个点
3. **每层加校验** — 入口、业务、环境、调试
4. **逐层测试** — 尝试绕过第 1 层，验证第 2 层接住

## 会话实例

Bug：空 `projectDir` 导致在源码目录里 `git init`

**数据流：**

1. 测试准备 → 空字符串
2. `Project.create(name, '')`
3. `WorkspaceManager.createWorkspace('')`
4. `git init` 跑在 `process.cwd()`

**加的四层：**

- 第 1 层：`Project.create()` 校验非空/存在/可写
- 第 2 层：`WorkspaceManager` 校验 projectDir 非空
- 第 3 层：`WorktreeManager` 测试中拒绝在 tmpdir 之外 git init
- 第 4 层：git init 前打堆栈日志

**结果：** 1847 个测试全部通过，bug 无法复现

## 关键洞察

四层都必要。测试期间，每层都拦住了其它层漏掉的 bug：

- 不同代码路径绕过入口校验
- mock 绕过业务逻辑检查
- 不同平台的边界情况需要环境守卫
- 调试日志定位结构性误用

**别停在一个校验点。** 每层都加检查。
