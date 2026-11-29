# FLASH 攻占屎山 v1.2.1

> **不靠单轮深度取胜，靠流程和证据链把屎山拆开。**
>
> 这是一套给 AI 编程助手用的协作治理体系：让它在改代码前先想清楚、改的时候有纪律、改完能证明自己没撒谎。
>
> 屎山＝spaghetti code，缠成一团的老代码。这套东西不指望模型一眼看穿它，而是靠「先取证、再动手、留证据」把它一层层拆开。

- 面向：DSH（DeepSeek Harness）用户
- 脚本实测环境：**Windows 10 19045 + PowerShell 7.4.17（Core）**；Windows 11、PowerShell 7.0～7.3、Windows PowerShell 5.1、macOS/Linux 脚本均未验证
- macOS/Linux：治理文件是纯文本，可手动复制；安装/自检/卸载脚本未在本包验证
- 全部内容：**主体简体中文**；第三方许可原文与 `grilling` 的上游英文正文保留英文。全部为纯文本（Markdown / PowerShell / YAML / Shell），无二进制、无运行期外部依赖
- 默认不碰你的任何代码，只往 `~/.dsh` 和你的项目根放治理文件
- **本包已脱敏**：不含任何真实项目名、真实用户路径、真实发布信息或本机专属配置

---

## 先分清两层：全局装一次，项目每个装一次

这套东西**不是装一次就自动覆盖所有仓库**。它分成两层：

| 层 | 装什么 | 装到哪 | 频率 |
|---|---|---|---|
| 全局层 | 总策略、12 个通用技能、许可声明、保护副本 | `~/.dsh/` | 每台机器一次（升级时重跑） |
| 项目层 | 项目契约、台账、SOP、活动卡模板、项目技能、项目自检 | 每个仓库根 | **每个项目各一次** |

- **只装全局不够。** 全局层让 AI 在所有项目里遵守同一套基本纪律；但项目层才提供项目自己的 `AGENTS.md`、`PROJECT-LEDGER.md`、构建/测试入口、所有权边界和活动卡。
- **全局层不要重复装。** 同一台机器通常只跑一次 `install.ps1`；升级包时再跑一次。
- **项目层必须逐个装。** `init-project.ps1` 只处理 `-Path` 指定的那一个目录；新增仓库时，对该仓库再跑一次，不会自动铺到其他项目。
- **不要把某个项目的项目层复制到另一个项目。** 每个项目的路径、命令、台账和门禁不同；复制会把别人的事实带进来。
- **只初始化一个项目也不够。** 其他项目仍然没有项目契约、台账和门禁；需要各自初始化。

---

## v1.2.1 的关键修订

1. **把全局层与项目层的安装边界写到首屏。** 明确“全局一次、每个项目各一次”，并在 `init-project.ps1` 结束时再次提醒。
2. **让许可声明随技能副本走。** `global/skills/` 与 `templates/project/skills/` 各带一份 `LICENSE` 和 `THIRD-PARTY-NOTICES.md`；安装/初始化后的技能树不再丢失第三方声明。
3. **修正 BMAD 商标符号。** 按上游原文使用 `BMad™` / `BMad Method™` / `BMad Core™`，并保留“无隶属或背书”说明。
4. **修正脱敏报告与事实描述。** 区分“真实用户路径”和“文档示例路径”，修正 `.gitattributes` 描述、文件数与 zip 大小口径。
5. **加固卸载恢复。** 安装标记中的备份路径必须落在安装根内；恢复时先复制到临时位置，再替换目标，避免复制失败直接丢数据；检测到符号链接/联接点时拒绝自动处理。

---

## v1.2 的关键修订

1. **影响三问接入拷问门。** 完成前的三问不再由主线程自查：必须调用 `grill-gate`。
2. **拷问门必须由子代理执行，而且由子代理当提问者。** 子代理加载 `grill-gate`，维护设计树与前沿，逐轮拷问主线程；主线程用证据回答。
3. **不是一轮回复就结束。** 同一名子代理贯穿全程，**至少两轮、每轮至少三问**，一轮一轮问到 `前沿状态：空 + 理由`、设计树结束。只回一轮、一轮就宣称空、主线程自问、或主线程列好问题让子代理一次作答，均视为未过门。
4. **子代理不可用即门禁失败。** 不得降级为主线程自问，不得宣称完成、构建、发布或部署。
5. **新增无人值守技能、更新拷问门与验证技能**，并删除旧版中以“主线程自问”为核心的措辞。

---

## 30 秒开始

```powershell
# 1. 全局层：每台机器装一次（会先备份你现有的 AGENTS.md）
pwsh -NoProfile -File install.ps1 -Nickname 老王

# 2. 自检全局层
pwsh -NoProfile -File verify.ps1

# 3. 项目层：每个仓库各装一次（把路径换成你自己的仓库）
pwsh -NoProfile -File init-project.ps1 -Path D:\code\my-repo -Name 我的项目
```

> **注意：第 3 步不是“给所有项目装一次”，而是“给当前 `-Path` 指定的这一个项目装一次”。** 有几个仓库就执行几次；新增项目时再执行一次。只做第 1 步，项目里没有契约和台账；只做第 3 步，机器上没有全局策略和通用技能。

装完做的一件事：打开 `~/.dsh/AGENTS.md`，确认昵称和你的习惯一致（不喜欢中文、不需要某些条款，直接删改——它就是给你改的）。

---

## 包里有什么

```text
flash-vs-spaghetti/
├─ LICENSE                                    ← 本包原创部分的许可（MIT）
├─ THIRD-PARTY-NOTICES.md                     ← 第三方版权声明（二次分发必须保留）
├─ .gitignore                                 ← 忽略本地备份/发布压缩包
├─ install.ps1 / verify.ps1 / uninstall.ps1   ← 全局安装、自检、卸载
├─ init-project.ps1                           ← 把项目模板铺到你的仓库
├─ README.md                                  ← 本文件
├─ MANIFEST.md                                ← 文件清单与来源
├─ VERIFICATION-REPORT.md                     ← 实测证据、支持范围与边界
├─ SANITIZATION-REPORT.md                     ← 脱敏核查方法与结果
├─ HOST-ACCEPTANCE.md                         ← 宿主侧逐轮拷问验收协议（第三方可执行）
├─ global/                                    ← 装到 ~/.dsh 的东西
│  ├─ AGENTS.md                               ← 全局治理策略
│  └─ skills/                                 ← 12 个通用技能 + 许可声明 + 保护副本
│     ├─ LICENSE                              ← 技能副本随行的 MIT 许可
│     ├─ THIRD-PARTY-NOTICES.md               ← 技能副本随行的第三方声明
│     ├─ _harness-policy/AGENTS.md            ← 策略被升级覆盖后的恢复源
│     ├─ grill-gate/                          ← 拷问门（核心：子代理逐轮拷问主线程）
│     ├─ grilling/                            ← 向用户提问的规范（核心）
│     ├─ brainstorming/  task-breakdown/  test-driven-development/
│     ├─ systematic-debugging/  verification-before-completion/
│     ├─ receiving-code-review/  read-project-index/
│     └─ record-requirement/  unattended-mode/  write-docs-zh/
├─ templates/project/                         ← 复制到你项目根的东西
│  ├─ AGENTS.md           项目根契约（原则、门禁、停止条件）
│  ├─ REQUIREMENT-ROUTER.md   请求路由（六轴 / 5 路 / 升档）
│  ├─ PROJECT-LEDGER.md       项目台账（唯一权威索引）
│  ├─ BATCH-REPAIR-SOP.md     修复流程外壳与门禁
│  ├─ BATCH-TEMPLATE.md       活动卡模板（字段与表格）
│  ├─ GOVERNANCE-SKILLS-MAP.md  治理文件→技能映射
│  ├─ TESTING.md / LOCAL-ENVIRONMENT.md / LOCAL-PITFALLS.md
│  ├─ docs/architecture/INDEX.md   架构与调用链索引
│  ├─ docs/design/ASSUMPTIONS.md   代码假设登记表
│  ├─ Governance/Active/           当前轮活动卡
│  ├─ Governance/Archive-ReadOnly/ 历史档案（默认不读）
│  ├─ skills/                      9 个项目专属技能 + 整卡范文 + 许可声明
│  │  ├─ LICENSE / THIRD-PARTY-NOTICES.md  ← 项目技能副本随行的许可与第三方声明
│  └─ tools/verify-governance.ps1  项目治理自检（最小门禁）
├─ optional/                                 ← 个人化可选段（默认不装）
│  ├─ session-index.md            跨会话检索
│  └─ offsite-backup.md           异地备份
└─ samples/example/                           ← 合成示例（只读参考，不装）
```

---

## 装之前：Windows 上可能挡住你的三件事

这三件事与包无关，是 Windows 的默认行为。**先处理，再装**，能省掉一小时的困惑：

| 你会看到 | 原因 | 修复（复制即用） |
|---|---|---|
| `无法加载文件 … 未对文件进行数字签名` | PowerShell 执行策略是 `Restricted` | `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass`（只影响当前窗口，退出即失效） |
| `此脚本已被系统阻止` / 双击闪退 | 从浏览器或网盘下载的 zip 会在解压后给文件打「网络标记」（MOTW） | 解压后先跑：`Get-ChildItem -Recurse \| Unblock-File` |
| `找不到路径` / 参数被空格拆开 | 解压路径含空格或中文 | 解压到短路径（如 `D:\gov-kit`），或给路径整体加引号 |

> 本地拷贝来的 zip 通常没有 MOTW，只有「下载」来的才有。

## 第一步：装全局层（每台机器一次）

```powershell
pwsh -NoProfile -File install.ps1 -Nickname 你的称呼
pwsh -NoProfile -File verify.ps1
```

`verify.ps1` 会逐项打印 PASS/FAIL，失败项会告诉你实际值和修复命令。全部 PASS 表示：包源与 `MANIFEST-FILES.txt` 一致、策略与技能已安装、已安装技能树与包源**双向**一致（源文件都在、字节相同、目标没有多余旧文件）、关键条款存在、编码与行尾合规。**它不能证明宿主模型真的执行了子代理逐轮拷问**——那要靠 `HOST-ACCEPTANCE.md` 的协议和项目活动卡里的 Q/A 记录来证明。详见 `VERIFICATION-REPORT.md`。

> `install.ps1`、`verify.ps1` 和 `init-project.ps1` 都会先校验 `MANIFEST-FILES.txt`：逐文件 SHA-256、字节数、且包源不得有未登记文件（`.git/` 除外）。包源被改坏或混入额外文件时，安装/初始化会直接拒绝，自检会失败。压缩包外层完整性用同目录的 `.zip.sha256` 核对。

**它会动你什么：**

| 动作 | 位置 | 安全性 |
|---|---|---|
| 覆盖全局策略 | `~/.dsh/AGENTS.md` | 先备份为 `AGENTS.md.bak-<时间戳>` |
| 复制 12 个技能 | `~/.dsh/skills/<名称>/` | 同名目录先备份（递归）；检测到符号链接/联接点时拒绝覆盖 |
| 复制技能许可声明 | `~/.dsh/skills/LICENSE`、`~/.dsh/skills/THIRD-PARTY-NOTICES.md` | 随技能树一起复制，二次分发时不丢版权声明 |
| 装保护副本 | `~/.dsh/skills/_harness-policy/` | 新增 |
| 写安装标记 | `~/.dsh/.flash-vs-spaghetti-install.json` | 记录本包写入的文件与 SHA-256，卸载时只按标记和哈希判定归属 |

**不想用脚本？** 手动复制内容等价，但**不受卸载脚本管理**：

1. `global/AGENTS.md` → `%USERPROFILE%\.dsh\AGENTS.md`（把 `{{USER_NICKNAME}}` 改掉）
2. `global/skills/*` → `%USERPROFILE%\.dsh\skills\`（包括 `LICENSE` 与 `THIRD-PARTY-NOTICES.md`）
3. 自检：`pwsh -NoProfile -File verify.ps1 -Manual`

> 手动复制不会写安装标记。之后运行卸载脚本时，它会保留无法确认归属的对象（不会误删），需要你手动清理。

---

## 第二步：给每个项目各装一次

> **这一步只处理 `-Path` 指定的一个仓库。** 有几个项目就执行几次；新增项目时再执行一次。它不会自动铺到其他仓库，也不会修改全局层。

在**治理包根目录**执行（把路径换成你自己的仓库）：

```powershell
pwsh -NoProfile -File init-project.ps1 -Path D:\code\my-repo -Name 我的项目
```

它会先校验包源清单，再复制模板、自动替换 `{{PROJECT_NAME}}`、跳过已存在的文件。加 `-Force` 才覆盖；**覆盖前会把每个被覆盖文件备份为 `<原文件>.bak-<时间戳>`**，并在输出里给出备份数量。项目 `skills/` 下会一并带上 `LICENSE` 与 `THIRD-PARTY-NOTICES.md`。

不想用脚本也行：把 `templates/project/` 的内容整个复制到仓库根，再把 `{{PROJECT_NAME}}` 手动改掉。效果一样。

**不要一次读完所有文件。** 首周只读 3 份：`AGENTS.md`（规则）、`PROJECT-LEDGER.md`（台账）、`LOCAL-ENVIRONMENT.md`（你自己的路径），知道 `Governance/Active/` 是放卡的地方就够。其余按 `AGENTS.md` 读取边界表的「读取时机」按需打开。

**想先看效果再决定？** 做 `docs/ONBOARDING-20MIN.md` 的演练：20 分钟走完「建卡→门禁→改一处→收口」，其中包含一次**故意让门禁报红**的判别力测试——如果清空字段它还是绿的，说明门禁是哑的，那就不值得用。

**装完必须做的三件事：**

1. 打开 `AGENTS.md`，替换 `{{PROJECT_NAME}}`，删掉「读取边界」表里不存在的文件行。
2. 打开 `LOCAL-ENVIRONMENT.md`，填上你的真实路径、工具、版本（这是唯一允许写本机绝对路径的地方）。
3. 跑一次项目自检：

   ```powershell
   pwsh -NoProfile -File tools/verify-governance.ps1
   ```

   第一次会报「活动卡」警告，正常——还没有活动卡。等你要处理第一个缺陷时再开卡。

**可选：启用提交门禁。** `init-project.ps1` 只复制 `tools/git-hooks/pre-commit`，**不会自动写 `.git/hooks`**。需要提交前自动跑治理自检时，按 `docs/ONBOARDING-20MIN.md` 第 4 步手动安装；不安装也不影响其他治理文件。启用后若机器找不到 `pwsh`，hook 默认**阻止提交**；只有显式设置 `GOVERNANCE_ALLOW_NO_PWSH=1` 才会跳过并打印原因。

**项目层要不要提交到 git？** 要。治理文件是项目资产，和代码一起版本化；活动卡也提交（它们是决策记录）。

---

## 日常怎么用

你**不需要记流程**。正常提需求就行，AI 会按这套规则自己走：

```text
你说需求 / 报 bug
        │
        ▼
REQUIREMENT-ROUTER 裁决（六轴：性质·证据·复杂度·风险·验收·清晰度）
        │
   ┌────┴─────┬──────────┬─────────────┐
   ▼          ▼          ▼             ▼
 治理变更    研究轮     修 bug        新需求
 (等授权)  (只查不改)  (批次 SOP)   5 路：Direct/Lite/Standard/Full/Discovery
                        │
                        ▼
              ┌── 收集与粗分（一个类别一个类别来）
              ├── 取证（先证实第一处分歧，禁止猜）
              ├── 前置拷问门：子代理逐轮拷问主线程
              ├── R0 修第一处错误决策
              ├── R1 删掉被替代的旧路径
              ├── R2 场景与反向测试
              ├── 后置拷问门：子代理逐轮拷问主线程
              └── 统一构建 → 一次部署 → 集中测试
                        │
                        ▼
              完成前：三问 → grill-gate → 子代理逐轮拷问到前沿为空
```

**你会反复看到的四个术语**（都给了白话解释）：

| 术语 | 白话 |
|---|---|
| 第一处分歧 | 第一个「代码以为是这样、实际不是这样」的地方。找到它才准改 |
| 拷问门 | 子代理不断提问、主线程拿证据回答，直到设计树所有分支都问完；不是填一张检查表 |
| 活动卡 | 一轮工作的档案：现在到哪一步、证据是什么、下一步做什么 |
| 反证次数 | 同一个问题，你的修复被现实推翻过几次。次数越多，越不许再打补丁 |

---

## 怎么确认它真的在起作用

1. **看技能有没有加载**：新开一个 DSH 会话，问「你现在有哪些技能」，应能看到 `grill-gate`、`grilling`、`unattended-mode` 等。
2. **看全局策略有没有生效**：让 AI 汇报一次工作，它应该用中文、先说结论和证据、称呼你为设定的昵称。
3. **看项目治理有没有生效**：在项目里报一个 bug，它应该先建活动卡、先取证，而不是直接改代码。
4. **看拷问门有没有真的执行**：完成前它应该启动子代理，由子代理逐轮提问，并把每轮 Q/A 落盘；如果只写一句“已自查、无风险”，就是没执行。`verify.ps1` 只能检查契约文本和安装树；第三方要按 `HOST-ACCEPTANCE.md` 记录同一子代理、至少两轮 Q/A 和 `前沿状态：空`，不能替它证明子代理真的跑了。

---

## 升级、卸载、恢复

| 场景 | 做法 |
|---|---|
| 升级到新版包 | 直接再跑 `install.ps1`。会清理旧版受管目录里的残留文件和已退休技能；若检测到你改过包内文件，会中止并提示先手动备份/移除 |
| 不要了 | `pwsh -NoProfile -File uninstall.ps1`（项目层手动删） |
| 想回到装之前 | `pwsh -NoProfile -File uninstall.ps1 -RestoreBackup`（只处理安装标记确认属于本包、且哈希未被改动的对象；用户自建同名项不会删） |
| DSH 升级把 `AGENTS.md` 冲掉了 | `Copy-Item "$env:USERPROFILE\.dsh\skills\_harness-policy\AGENTS.md" "$env:USERPROFILE\.dsh\AGENTS.md" -Force` |
| 技能目录被清空 | 用 `~/.dsh/skills` 里的 git 仓恢复（建议先 `git init` 并提交一次） |

**强烈建议**：给 `~/.dsh/skills` 建个 git 仓并推到本机之外（U 盘、另一台机器、私有远端）。原因很实在：仓库和被保护的文件在同一台机器上，机器坏了会一起没。做法见 `optional/offsite-backup.md`。

---

## 常见问题

**Q：这些东西会不会让 AI 变慢、变啰嗦？**
会多几步思考，但省掉的是「改错方向再返工」的轮次。如果你觉得太重，先保留最核心的三条：先读契约、根因优先、证据先于断言；再把拷问门简化为最少“子代理逐轮问到前沿为空”，不要省掉外部提问者。

**Q：为什么全是中文？**
这套方法是给中文使用者写的；术语第一次出现都有白话解释（这是硬规则：禁止纯术语沟通）。代码、命令、标识符仍然是英文。

**Q：为什么拷问门必须用子代理，不能主线程自问？**
主线程既出方案又给自己打分，很难发现自己的前提错误。子代理拿不到主线程的结论，只拿事实和任务书，逐轮提问，才能把“没意识到的假设”问出来。只回一轮也不够：第一轮通常只能问表层，后续轮次才会碰到真正的分歧。

**Q：子代理不可用怎么办？**
记录“拷问门未完成（附失败证据）”，不要自问替代，不要宣称完成。无人值守模式下，该模块标 `SKIPPED`，继续其他模块。

**Q：12 个技能够吗？我想要更多。**
够。技能不是越多越好——每个技能都会占用 AI 的注意力。先跑两周，缺什么再补。`samples/example/` 只是一张合成卡的形状参考，不是真实项目档案。

**Q：安装中途失败会留下半成品吗？**
`install.ps1` 会先备份当前受管对象，替换阶段用 `try/catch` 回滚；若某个文件被其他程序锁住导致回滚也失败，输出会提示具体路径，rollback 备份会保留，解锁后可重跑或手动恢复。升级时旧安装标记不会在失败前被覆盖。

**Q：`init-project.ps1` 会自动启用 Git hook 吗？**
不会。它只复制 `tools/git-hooks/pre-commit`，不会写 `.git/hooks`，也不会改 `core.hooksPath`。要启用请按 `docs/ONBOARDING-20MIN.md` 第 4 步手动安装；这是为了让“复制文件”和“改变提交行为”分开，避免悄悄覆盖你已有的 hook。

**Q：没有 PowerShell 怎么办（macOS / Linux）？**
治理文件都是纯文本，可以直接复制；**安装/自检/卸载脚本未在 macOS/Linux 验证**，不要假定它们和 Windows 一样工作。Windows 上请用 PowerShell 7.0+，Windows PowerShell 5.1 不支持。手动装法见「第一步」；自检可以跳过，或用 `grep` 做等价检查：

```bash
ls ~/.dsh/skills/*/SKILL.md | wc -l   # 应为 12 + _harness-policy 不算
grep -c '拷问门' ~/.dsh/AGENTS.md      # 应 ≥1
```

**Q：我改了全局策略，副本没同步怎么办？**
`verify.ps1` 会报「保护副本与全局策略逐字一致」失败。同步命令：

```powershell
Copy-Item "$env:USERPROFILE\.dsh\AGENTS.md" "$env:USERPROFILE\.dsh\skills\_harness-policy\AGENTS.md" -Force
```

---

## 这套东西的来源

来自长期、真实的软件项目治理实践：踩过的坑、被推翻的修复、反复出现的坏习惯，逐条固化成规则。所有项目专属信息、真实路径与发布资料均已移除；示例为合成占位。

核心思想只有一句话：**别让 AI 用「看起来完成了」代替「真的完成了」。**

---

## 许可与致谢

**本包原创部分**（治理文件、脚本、原创技能）用 **MIT** 许可，见 `LICENSE`。

**包内含的第三方衍生内容**（已按各自许可保留声明）：

| 致谢 | 用在哪 |
|---|---|
| [obra/superpowers](https://github.com/obra/superpowers)（MIT，© 2025 Jesse Vincent） | 若干通用技能（brainstorming、systematic-debugging、test-driven-development 等）为其中文改写 |
| [garrytan/gstack](https://github.com/garrytan/gstack)（MIT，© 2026 Garry Tan） | 研究轮技能参考其 `investigate` 的方法论 |
| [BMAD-METHOD](https://github.com/bmad-code-org/BMAD-METHOD)（MIT + 商标条款，© 2025 BMad Code, LLC） | 研究轮技能参考其 recon 技能族思路；**本包与 BMad 官方无关联**，BMad™ 是其商标 |
| [mattpocock/skills](https://github.com/mattpocock/skills)（MIT，© 2026 Matt Pocock） | `grilling` 技能的英文主体使用其 MIT 许可文本（设计树／前沿／逐轮问答），后附本地中文落盘补充；**不声称与上游最新版逐字一致** |

完整版权声明与许可全文见 `THIRD-PARTY-NOTICES.md`。

> **二次分发请整份保留 `LICENSE` 与 `THIRD-PARTY-NOTICES.md`。** 这不是客套——MIT 要求所有副本都带版权声明，删掉就违约了。
