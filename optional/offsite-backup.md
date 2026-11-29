# 可选段：异地备份

> **默认不安装，但强烈建议做。** 适用场景：你希望 `~/.dsh/skills` 里的治理资产在硬盘坏掉、误删、重装系统后还能拿回来。

## 为什么要「异地」

一个真实事故：治理仓和被保护的策略文件都在同一个用户目录下，有人做了一次清理，两者一起消失，且没有任何外部副本。**仓库和它保护的文件放在同一台机器上，等于没有备份。**

## 最小做法（推荐）

```powershell
cd $env:USERPROFILE\.dsh\skills
git init
git add -A
git commit -m "初始提交：治理技能"
git remote add offsite D:\backup\skills.git
git push -u offsite main
```

其中 `D:\backup\skills.git` 是另一个盘/移动硬盘上的裸库。用裸库（bare repo）而不是工作副本，避免两边状态互相污染：

```powershell
git init --bare D:\backup\skills.git
```

## 更好的做法

推到本机之外：私有 GitHub/Gitee 仓库、NAS、或加密后传到网盘。

```powershell
git remote add origin git@github.com:你的账号/dsh-skills.git
git push -u origin main
```

## 恢复演练（别跳过）

推送成功 ≠ 能恢复。至少做一次完整演练：

```powershell
git clone D:\backup\skills.git D:\tmp\restore-test
# 检查克隆出来的目录是否含 _harness-policy/AGENTS.md 与 12 个技能
Copy-Item D:\tmp\restore-test\_harness-policy\AGENTS.md $env:USERPROFILE\.dsh\AGENTS.md -Force
```

## 纪律

- **每次改完 `~/.dsh/AGENTS.md`，同步 `_harness-policy/AGENTS.md` 副本并提交**，否则副本漂移，恢复时退回旧版。
- 提交前 `git status` 看一眼，不要 `git add -A` 把无关文件扫进去。
- 行尾：在 `.gitattributes` 里对 `_harness-policy/**` 设置 `-text`，禁止行尾转换——否则恢复出来的文件与原件的字节不一致。

