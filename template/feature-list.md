<!--
  feature-list.md 元模板。

  规则：
  1. 每条 feature 的目标颗粒度：30–60 分钟、3–10 个文件改动、1 条清晰的"完成判定"。
     太大 → 一轮做不完、context 撑不住；太小 → token 浪费在 session 切换。
  2. ID 用 F<phase>.<seq>，progress file 和 git commit message 都通过 ID 引用。
  3. 阶段（Phase）按依赖排序：基础设施 → 数据层 → 业务功能 → 打磨。
  4. 每条尽量带一句"完成判定"——能让 Stop hook 写得更精确。
  5. runner 启动后**禁止增删条目**，只允许打 [x]。
-->

# Feature List · <PROJECT_NAME>

## Phase 1: 基础设施
- [ ] F1.1 项目骨架：<例：pyproject.toml / FastAPI hello world / pytest 配置>。完成判定：`<你的 dev server 启动命令>` 能起 + `<test runner>` 跑得起来（哪怕 0 条用例）。
- [ ] F1.2 数据层基础：<例：SQLAlchemy engine / session factory / Base 类>。完成判定：`from app.db import Session` 不报错。
- [ ] F1.3 迁移工具：<例：Alembic 初始化 + 第一条 noop migration>。完成判定：`alembic upgrade head` exit 0。
- [ ] F1.4 e2e 测试脚手架：<例：httpx 启动真实 server 的 fixture>。完成判定：`pytest tests/e2e/test_smoke.py` 通过且确实命中了 server。

## Phase 2: <核心域 1，例：Auth>
- [ ] F2.1 <模型 + migration>。完成判定：<...>。
- [ ] F2.2 <第一个写入端点>。完成判定：<...>。
- [ ] F2.3 <第一个读取端点>。完成判定：<...>。
- [ ] F2.4 <鉴权中间件 + 受保护路由 fixture>。完成判定：<...>。

## Phase 3: <核心域 2，例：Students>
- [ ] F3.1 <模型 + migration>。完成判定：<...>。
- [ ] F3.2 <CRUD 端点（POST/GET/GET:id/PUT/DELETE）>。完成判定：<...>。
- [ ] F3.3 <搜索/筛选>。完成判定：<...>。

## Phase 4: <核心域 3>
- [ ] F4.1 <...>
- [ ] F4.2 <...>
- [ ] F4.3 <...>

## Phase 5: <核心域 4>
- [ ] F5.1 <...>
- [ ] F5.2 <...>
- [ ] F5.3 <...>

## Phase 6: 打磨
- [ ] F6.1 <例：OpenAPI 文档 review>
- [ ] F6.2 <例：覆盖率检查 ≥80% 全模块>
- [ ] F6.3 <例：README，含 setup / run / test 说明>
