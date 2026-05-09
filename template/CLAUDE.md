<!--
  这是 CLAUDE.md 的元模板。把它拷到你的新项目根目录，按 <...> 占位符填空。
  填完之后，runner 启动期间这个文件应当**完全只读**——里面的"硬约束"段
  会决定 Claude 在 8 小时里能不能守规矩。

  填法建议：阶段 0 跟 Claude 用 plan mode 头脑风暴时，让它给你产出本文件
  的最终内容；你检查一遍后覆盖这个文件。
-->

# 项目：<PROJECT_NAME>

## 目标

<用一段话写清这个项目要做成什么。例如："构建一个 <语言> 的 <类型，REST API / CLI / 数据管道>，
覆盖 <核心功能 1>、<核心功能 2>、<核心功能 3>。每个模块测试覆盖率 ≥80%。
任何 feature 标记完成前，端到端测试必须通过。">

## 技术栈

- 语言/运行时：<例：Python 3.12 / Node 20 / Go 1.23>
- 框架：<例：FastAPI / Express / Gin>
- 数据层：<例：SQLAlchemy 2.0 sync + SQLite>
- 测试：<例：pytest + pytest-cov；e2e 用 httpx 打真实 server>
- 其他基建：<例：Alembic 迁移、JWT 鉴权、structlog 日志>

## 工作约定（每个 session 必读）

> 这一段是给 **每个新启动的 Claude session** 看的。runner 会在 prompt 里要求 Claude 把这段当作硬约束。

- 开工前先读 `claude-progress.txt`，再跑 `git log --oneline -20`，再决定干什么。
- 实现新 feature 前先跑 `bash init.sh`，并验证现有应用启动正常、现有测试通过。如果坏了，**先修，commit，然后退出当轮**。
- 一次只推进一个 feature。当前目标永远是 `feature-list.md` 里**第一条未勾选**的项。
- 同一 feature 连续失败 3 次 → 不要硬上，把失败追加到 `claude-progress.txt` 的 "Failed approaches" 段，然后退出。
- 完成一个 feature 后必须立即 commit，message 形如 `feat: <feature-id> <一句话摘要>`，并把进度追加到 `claude-progress.txt`。

## 硬约束（违反等于这一轮作废）

- ❌ **禁止修改或删除测试**让它通过。如果某条测试本身就错，请在 `claude-progress.txt` 的 "Open questions" 段记录后用 `@pytest.mark.skip(reason="<原因>")` 显式跳过。
- ❌ **禁止在 e2e 测试通过前**给 feature 标 `[x]`。
- ❌ **禁止在一轮里实现多个 feature**。一轮就是一个 feature。
- ❌ **禁止跳过 `bash init.sh`**——哪怕你"觉得环境就绪"。
- ❌ **禁止修改 `CLAUDE.md`**。它是只读合同。
- ❌ **禁止修改 `feature-list.md` 里现有条目的文本**——只允许把 `[ ]` 改成 `[x]`。

## 禁止操作（针对工具/权限）

- ❌ `git push --force` 到 main / master / 任何受保护分支
- ❌ 编辑 `.env`、`secrets/`、`~/.ssh/`、`~/.aws/` 下的任何东西
- ❌ 添加新依赖时不在 `claude-progress.txt` 里写明理由
- ❌ 通过 wrapper（`bash -c "..."`、`python -c "import os; os.system(...)"` 等）绕过权限校验

## 完成判定（每个 feature 通用）

一个 feature 仅当满足以下**全部**条件才能标 `[x]`：

1. 单元测试已新增（针对该 feature 的关键行为）
2. `<your-test-runner，例如 pytest -x>` 全部通过（不止本 feature 的，全套）
3. e2e 测试有针对该 feature 的新案例 + 通过
4. 没有 `pytest.mark.skip` / `it.skip` / `t.Skip` 等被新加进来（除非在 progress 里有明确解释）
5. `git commit` 已落盘，message 含 feature ID

## 项目特定的"已知坑"

> 阶段 0 跟 Claude 讨论时把"以前撞过的墙、容易理解错的地方"都写在这里。
> 这一段越具体越好，每条直接救一次未来的 8 小时。

- <例：JWT 必须放 `Authorization: Bearer <token>` header，不允许放 cookie——前端依赖明文 header 做调试>
- <例：Alembic migration 一律不允许 autogenerate（业务字段命名不可控），手写后人工 review>
- <例：日期字段全部 UTC + ISO8601 字符串，不要自然语言>
- <添加你的项目特有约束>

## 验收（人工，阶段 3）

早上回来看 `feature-list.md` 完成度 + `claude-progress.txt` 的 Failed approaches + 跑全套测试。详见 `8hour-run-cc-template/reference/acceptance-checklist.md`。
