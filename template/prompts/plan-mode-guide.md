# 阶段 0 · Plan Mode 引导词

> 把这份文档里 `## 引导词正文` 那段贴到 Claude Code 的 plan mode 里（按 `Shift+Tab` 切到 plan mode）。
> 占位符 `<...>` 替换成你项目的真实情况。
> 跟 Claude 来回 3–6 轮，让它最终输出 `CLAUDE.md` 和 `feature-list.md` 两份文件的正文。

---

## 引导词正文（贴这段）

```
我要做一个 <一句话项目描述，例如："Python + FastAPI 的学生管理 REST API">。

技术栈定：
- 语言/运行时：<Python 3.12 / Node 20 / Go 1.23>
- 框架：<FastAPI / Express / Gin>
- 数据层：<SQLAlchemy 2.0 sync + SQLite>
- 测试：<pytest + pytest-cov，e2e 用 httpx 打真实 server>
- 其他基建：<JWT 鉴权、Alembic 迁移、structlog 日志>

业务范围（必须覆盖的核心域）：
- <模块 1，例：auth>
- <模块 2，例：students>
- <模块 3，例：courses>
- <模块 4，例：classes>
- <模块 5，例：grades>

我接下来要把这个项目交给一个长跑（约 8 小时）的 Claude Code runner，每一轮起一个全新 session 推进
"feature-list.md 里第一条未完成的 feature"。所以请你帮我做两件事：

1. 把这个项目拆成一份 feature 列表，要求：
   - 每条 feature 30–60 分钟、3–10 个文件改动、有清晰的"完成判定"（最好能写成 e2e 测试通过这种可执行判据）
   - 用 ID F<phase>.<seq>，phase 按依赖排序
   - 每条要明确包含"测试"和"e2e 验证"，不要把"写测试"作为单独 feature
   - 如果某条会依赖前面的 feature，依赖关系要在描述里写明

2. 帮我起草 CLAUDE.md，里面要有：
   - 项目目标（一段话）
   - 技术栈（按上面的）
   - 工作约定（每个 session 必读的部分）
   - 硬约束（违反等于这一轮作废，比如"禁止改测试让它通过"）
   - 项目特定的"已知坑"——这一段你帮我想想，根据上面这个栈和业务，有哪些常见的、容易让 AI 走错路的点？

注意：
- 你现在在 plan mode，**只讨论、不写文件**。我先看你的方案，来回几轮对齐之后，最后我会让你把
  CLAUDE.md 和 feature-list.md 的最终正文整段输出，我手动复制。
- 拆 feature 时如果某条不够清楚，请反过来问我（"这里你想用 A 还是 B？"），不要替我做关键判断。
- 输出 feature 列表前，先用一段话讲讲你的拆分策略和你考虑的依赖顺序，让我先确认。
```

---

## 期望的对话节奏

| 轮次 | 你说 | Claude 应当回 |
|---|---|---|
| 1 | 上面那段引导词 | 拆分策略 + 高层 phase 结构 + 几个反问（用 A 还是 B、要不要 X 模块、e2e 用哪个工具） |
| 2 | 回答那些反问，可能补充几个约束 | 调整后的 phase 结构 + 第一版 feature 列表草稿 |
| 3–4 | "F2.3 太大，拆成 register/login/middleware 三个" / "F4.2 跟 F4.3 合并" 这种细调 | 第二版 feature 列表 + 项目特定坑位的初稿 |
| 5 | "OK，把 CLAUDE.md 和 feature-list.md 的最终正文整段输出给我" | 两份文件的完整正文 |
| 6（落盘） | 退出 plan mode，把内容贴进 `CLAUDE.md` 和 `feature-list.md`，commit | — |

## 自检：阶段 0 能离开了吗

离开 plan mode 之前问自己：

- [ ] 我能用一句话说清这个项目的成功标准吗？
- [ ] feature-list.md 里**最大**的那条 feature，估时不超过 60 分钟吗？
- [ ] feature-list.md 里**最小**的那条 feature，估时不少于 15 分钟吗？（小于 15 分钟就该和邻居合并）
- [ ] 每条 feature 的"完成判定"我都看得懂、能在凌晨 3 点替机器判？
- [ ] CLAUDE.md 里"项目特定的已知坑"至少有 3 条？（少于 3 条说明你还没真正想清楚这个项目）
- [ ] 我已经准备好把这两个文件视作合同、整夜不改？

如果有任何一项答 No，回去再聊一轮。**这是值得多花 20 分钟的事**。
