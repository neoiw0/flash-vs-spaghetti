# 根因追溯

## 概述

Bug 常在调用栈深处显现（在错误目录 git init、文件建错位置、数据库用错路径打开）。直觉是在报错处修，但那是在治症状。

**核心原则：** 沿调用链一路回溯，找到最初的触发点，在源头修。

## 何时使用

```dot
digraph when_to_use {
    "Bug 出现在调用栈深处？" [shape=diamond];
    "能向上追溯吗？" [shape=diamond];
    "在症状点修" [shape=box];
    "追溯到最初触发点" [shape=box];
    "更好：再加纵深防御" [shape=box];

    "Bug 出现在调用栈深处？" -> "能向上追溯吗？" [label="是"];
    "能向上追溯吗？" -> "追溯到最初触发点" [label="是"];
    "能向上追溯吗？" -> "在症状点修" [label="否 - 死胡同"];
    "追溯到最初触发点" -> "更好：再加纵深防御";
}
```

**适用：**

- 错误发生在执行深处（不在入口）
- 堆栈显示很长的调用链
- 不清楚坏数据从哪来
- 需要找到哪个测试/代码触发问题

## 追溯过程

### 1. 观察症状

```
Error: git init failed in ~/project/packages/core
```

### 2. 找直接原因

**哪段代码直接导致这个？**

```typescript
await execFileAsync('git', ['init'], { cwd: projectDir });
```

### 3. 问：谁调用了它？

```typescript
WorktreeManager.createSessionWorktree(projectDir, sessionId)
  → called by Session.initializeWorkspace()
  → called by Session.create()
  → called by test at Project.create()
```

### 4. 继续向上追

**传进来的是什么值？**

- `projectDir = ''`（空字符串！）
- 空字符串作 `cwd` 会解析成 `process.cwd()`
- 那是源码目录！

### 5. 找最初触发点

**空字符串从哪来？**

```typescript
const context = setupCoreTest(); // Returns { tempDir: '' }
Project.create('name', context.tempDir); // Accessed before beforeEach!
```

## 加堆栈日志

手工追不动时加插桩：

```typescript
// 在出问题的操作之前
async function gitInit(directory: string) {
  const stack = new Error().stack;
  console.error('DEBUG git init:', {
    directory,
    cwd: process.cwd(),
    nodeEnv: process.env.NODE_ENV,
    stack,
  });

  await execFileAsync('git', ['init'], { cwd: directory });
}
```

**关键：** 测试里用 `console.error()`（logger 可能不显示）

**运行并抓取：**

```bash
npm test 2>&1 | grep 'DEBUG git init'
```

**分析堆栈：**

- 找测试文件名
- 找触发调用的行号
- 识别模式（同一个测试？同一个参数？）

## 定位制造脏数据的测试

测试期间出现了脏数据但不知道是哪个测试：

用本目录的二分脚本 `find-polluter.sh`：

```bash
./find-polluter.sh '.git' 'src/**/*.test.ts'
```

逐个跑测试，遇到第一个制造者就停。用法见脚本。

## 真实例子：空 projectDir

**症状：** `.git` 被建在 `packages/core/`（源码目录）

**追溯链：**

1. `git init` 跑在 `process.cwd()` ← 空 cwd 参数
2. WorktreeManager 收到空 projectDir
3. Session.create() 传了空字符串
4. 测试在 beforeEach 之前读了 `context.tempDir`
5. setupCoreTest() 初始返回 `{ tempDir: '' }`

**根因：** 顶层变量初始化时读了空值

**修复：** 把 tempDir 改成 getter，在 beforeEach 之前访问就抛错

**同时加了纵深防御：**

- 第 1 层：Project.create() 校验目录
- 第 2 层：WorkspaceManager 校验非空
- 第 3 层：NODE_ENV 守卫拒绝在 tmpdir 之外 git init
- 第 4 层：git init 前打堆栈日志

## 关键原则

```dot
digraph principle {
    "找到直接原因" [shape=ellipse];
    "能再上一层吗？" [shape=diamond];
    "向上回溯" [shape=box];
    "这是源头吗？" [shape=diamond];
    "在源头修" [shape=box];
    "每层都加校验" [shape=box];
    "Bug 不可能发生" [shape=doublecircle];
    "绝不只修症状" [shape=octagon, style=filled, fillcolor=red, fontcolor=white];

    "找到直接原因" -> "能再上一层吗？";
    "能再上一层吗？" -> "向上回溯" [label="是"];
    "能再上一层吗？" -> "绝不只修症状" [label="否"];
    "向上回溯" -> "这是源头吗？";
    "这是源头吗？" -> "向上回溯" [label="否 - 继续"];
    "这是源头吗？" -> "在源头修" [label="是"];
    "在源头修" -> "每层都加校验";
    "每层都加校验" -> "Bug 不可能发生";
}
```

**绝不只在报错处修。** 回溯找到最初触发点。

## 堆栈技巧

- **测试里：** 用 `console.error()`，logger 可能被吞
- **操作前打点：** 在危险操作前打日志，不是失败之后
- **带上下文：** 目录、cwd、环境变量、时间戳
- **抓堆栈：** `new Error().stack` 显示完整调用链

## 真实效果

来自一次调试（2025-10-03）：

- 五层回溯找到根因
- 在源头修（getter 校验）
- 加 4 层防御
- 1847 个测试通过，零脏数据
