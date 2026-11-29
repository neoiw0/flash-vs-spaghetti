# 第三方声明（THIRD-PARTY-NOTICES）

本包包含或衍生自以下开源项目。按各自许可证要求，版权声明与许可文本随包分发。

如果你要二次分发本包，请**整份保留本文件**。

## 许可范围

本包作者原创部分（治理文件、脚本、原创技能）按根目录 `LICENSE` 的 MIT 条款授权；本文件列出第三方衍生内容的版权与许可。MIT 许可不改变第三方内容的版权归属与许可条件。

## 清单

| 组件 | 上游 | 许可证 | 本包中的使用方式 |
|---|---|---|---|
| superpowers 技能族 | [obra/superpowers](https://github.com/obra/superpowers) | MIT | `global/skills/` 下 `brainstorming`、`systematic-debugging`、`test-driven-development`、`verification-before-completion`、`receiving-code-review` 等技能为其**中文改写/衍生**；`task-breakdown` 的卡片/接口结构参考其 `writing-plans`，正文为中文重写 |
| gstack `investigate` 技能 | [garrytan/gstack](https://github.com/garrytan/gstack) | MIT | `templates/project/skills/research-round/SKILL.md` 的「设计出处」表引用其方法论（降级与信任边界、单向门、选项拆分等） |
| BMAD-METHOD recon 技能族 | [bmad-code-org/BMAD-METHOD](https://github.com/bmad-code-org/BMAD-METHOD) | MIT + 商标条款 | 同上，`research-round` 的「设计出处」表引用其 `skills/bmad-deep-recon/` 的流程思路 |
| grilling 技能 | [mattpocock/skills](https://github.com/mattpocock/skills)（`skills/productivity/grilling/`） | MIT | `global/skills/grilling/SKILL.md` 的英文主体使用其 MIT 许可文本，后附本地补充的中文「落盘形态」段；**不声称与上游最新版逐字一致** |

---

## MIT 许可证（superpowers）

Copyright (c) 2025 Jesse Vincent

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

---

## MIT 许可证（mattpocock/skills）

Copyright (c) 2026 Matt Pocock

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

---

## MIT 许可证（gstack）

Copyright (c) 2026 Garry Tan

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

---

## MIT 许可证（BMAD-METHOD）

Copyright (c) 2025 BMad Code, LLC

This project incorporates contributions from the open source community.
See [CONTRIBUTORS.md](https://github.com/bmad-code-org/BMAD-METHOD/blob/main/CONTRIBUTORS.md) for contributor attribution.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

### BMAD 商标声明

BMad™, BMad Method™, and BMad Core™ are trademarks of BMad Code, LLC,
covering all casing and variations (including BMAD, bmad, BMadMethod,
BMAD-METHOD, etc.). The use of these trademarks in this software does not
grant any rights to use the trademarks for any other purpose.

**中文说明**：`BMad™`、`BMad Method™`、`BMad Core™` 是 BMad Code, LLC 的商标。
本项目只是**参考了其方法论思路**，与 BMad Code, LLC 无任何隶属或背书关系；
请勿将本包称为「BMAD 中文版」或以 BMAD 名义宣传。

---

## 上游核对记录

- 核对日期：2026-11-29。
- 上述四个公开仓库的许可证均为 MIT；BMAD-METHOD 另含商标条款。
- `mattpocock/skills` 的 `grilling` 上游文件在核对时为 commit `d2f09a18e6a6c65c55f1271ba08dfeaf06f0bed3`；本包保留的是较早的 MIT 许可文本并加本地中文段，**不以“最新版逐字一致”作为承诺**。
- 如上游后续修改许可证或商标条款，二次分发者应重新核对；本文件不能替代法律意见。

---

## 其他说明

1. **改写和原文复制都算衍生使用。** 本包里既有中文改写（superpowers 系技能），也有英文主体保留（`grilling`），两者都受原 MIT 许可约束，因此保留上述全部声明。
2. **`global/skills/systematic-debugging/condition-based-waiting-example.ts`** 源自上游示例，其中 `~/threads/thread-manager` 等导入路径属于原项目（Lace）结构，**不能直接运行**，仅作写法参考。
3. 本包**不含** DeepSeek Harness（DSH）的任何代码，也不含任何第三方二进制或 npm/Python 依赖。
4. 本文件按「分发即保留」设计：你可以修改本包内容，但请保留本文件与 `LICENSE`。`global/skills/` 与 `templates/project/skills/` 中各有一份同内容副本，安装/初始化后会随技能树一起落盘。
