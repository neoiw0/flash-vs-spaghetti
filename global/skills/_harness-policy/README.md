# harness 策略文件版本保护

本目录存放**不在版本控制下**的 harness 级文件的权威副本，供 DSH 升级/重装覆盖后恢复。

| 副本 | 原始位置 | 恢复命令 |
|---|---|---|
| `AGENTS.md` | `~/.dsh/AGENTS.md`（`<用户目录>\.dsh\AGENTS.md`） | `Copy-Item "$env:USERPROFILE\.dsh\skills\_harness-policy\AGENTS.md" "$env:USERPROFILE\.dsh\AGENTS.md" -Force` |

## 为什么需要

`~/.dsh` 本身通常**不是** git 仓（只有 `~/.dsh/skills` 可以做成仓），而 `~/.dsh/AGENTS.md` 会被 DSH 升级/重装覆盖。
它自己写着「升级覆盖后需重新应用」，却没有权威副本，一旦被覆盖就只能凭记忆重建。建立本目录就是为了消除这个缺口。

## 纪律

1. **改 `~/.dsh/AGENTS.md` 后必须同步本目录副本并提交**（`Copy-Item` 覆盖过来 → `git add -- _harness-policy/AGENTS.md` → 限定路径提交）。
   不同步的后果：副本漂移，将来"恢复"会把文件退回旧版。
2. 副本是**纯净镜像**（内容逐字等于 `~/.dsh/AGENTS.md`），不要在本目录副本里加注释或说明——说明一律写在本 `README.md`。
3. 恢复后核对一致性：`Compare-Object (Get-Content 副本) (Get-Content 原件)` 应无差异。
4. **行尾已锁定**：仓根 `.gitattributes` 对 `_harness-policy/**` 设置 `-text`（禁止行尾转换）。原因：仓级 `core.autocrlf=true` 会让检出把 LF 转 CRLF，而原件是纯 LF——不锁定的话"恢复"回来的是 CRLF 版本，逐字还原就不成立。**不要**给本目录加 `text=auto` 之类的规则。
5. **本目录不是技能目录**（无 `SKILL.md`，且以 `_` 前缀命名）。它是 `~/.dsh/skills` 下唯一的非技能子目录；若 DSH 技能扫描因此报错或异常，把本目录整体移到仓外其他位置，并同步修改 `AGENTS.md` 的「维护」条款指向。
