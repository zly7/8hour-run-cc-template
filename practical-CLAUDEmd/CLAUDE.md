# Project Workspace

{这里放置你的目标：用一句话描述项目要达成的结果或核心用途。}

## 团队

- **技术负责人** — 全栈开发 + system builder。本仓库文档驱动研发模式的搭建者
- **产品负责人** — 产品经理。主导产品方向
- **产品协作者** — 产品实习生。产品负责人的主要协作者
- **设计负责人** — 全能设计师。UX/UI/交互设计

文档 owner 分工默认规则：
- 产品 spec → 产品负责人
- 设计 spec → 设计负责人
- 技术/架构 → 技术负责人

## 技术栈

- Runtime: Bun
- Package manager: Bun
- Monorepo: TBD
- 前端: TBD
- 后端: TBD（多微服务架构）

## 文档导航（渐进式阅读）

本项目采用文档驱动开发。所有工作以 `docs/` 为起点。

### Level 0: 理解做事方式

先读完 philosophy，再做任何事：

1. `docs/00-philosophy/collaboration-model.md` — Human & Agent 协作模型
2. `docs/00-philosophy/docs-driven-development.md` — 文档驱动开发流程、wikilink 契约、约束清单
3. `docs/00-philosophy/iteration-lifecycle.md` — 从讨论到上线的完整生命周期

### Level 1: 理解项目全貌

- `docs/INDEX.md` — 全局文档导航
- `docs/02-product/vision.md` — 产品定位
- `docs/02-product/primitives.md` — 核心概念定义（Story / Show / Chapter / Interaction / Asset 等原语）
- `docs/02-product/user-flows.md` — 顶层用户动线（Creator 5 phase + Consumer 主动线 + 分支动线占位）
- `docs/02-product/roadmap.md` — MVP V1 交付阶段划分（Phase 0a-6）
- `docs/04-technical/architecture.md` — 系统架构（6 服务 + P1-P10 原则 + MQ 拓扑）
- `docs/04-technical/data-model.md` — 核心数据模型（业务 schema + Agent 运行时 schema）
- `docs/REGISTRY.md` — Feature / Decision ID 登记表

### Level 2: 理解具体任务

根据任务类型进入对应域的 INDEX.md：
- 产品相关 → `docs/02-product/INDEX.md`
- 设计相关 → `docs/03-design/INDEX.md`
- 技术相关 → `docs/04-technical/INDEX.md`
- 测试相关 → `docs/05-testing/INDEX.md`

### Level 3: 理解具体 feature

从 feature-registry（`bun docs:views` 生成）找到 feature，沿 wikilink 下钻到各域的文档。

## Subagent 与 Agent Team 规则

在本项目中，所有 subagent 必须使用最强模型和最高推理等级：

- **Model**: `opus`（始终使用最强模型）
- **Effort**: `max`（始终使用最高推理等级）

不要使用默认的低版本模型。无论是 `Agent()` 调用、skill 中的 `context: fork`、还是 agent team 的 teammate，都必须遵守此规则。

项目级 agent 定义在 `.claude/agents/` 中，已预设 model 和 effort。优先使用项目级 agent 而不是 built-in agent type。

## Agent 行为规范

### 必须做的

- **先读后做**：在做任何改动前，读完相关的产品 spec、设计 spec、技术设计和测试计划。不确定哪些相关？跑 `bun docs:graph` 看依赖图
- **先理解后动手**：修改代码前先理解为什么这样设计——查 `docs/01-decisions/` 和相关文档的 wikilink 链路
- **多方案比较**：宁可多分析几种方案再动手，不要选第一个想到的方案。重要决策写 decision record
- **文档同步**：任何代码变更都要检查是否需要同步更新 docs。改了 docs 就跑 `bun docs:impact`
- **影响分析**：修改文档后，运行 `bun docs:impact <file>` 检查影响范围，逐一确认下游文档是否仍然一致
- **一致性校验**：完成所有文档工作后，运行 `bun docs:check` 确保全局无告警
- **wikilink 引用**：文档中引用其他文档时，必须使用 `[[wikilink]]` 格式
- **ID 登记**：创建新 Feature 或 Decision 前，先在 `docs/REGISTRY.md` 中分配编号
- **Review 规则同步**：当你做以下任一事情时，**对照 `docs/04-technical/review-policy.md` 的「扩展触发条件」表**，判断是否需要扩展 `.coderabbit.yaml` / `~/.claude/agents/commits-reviewer.md`：
  - 新建 `services/<name>/` / `packages/<name>/` / `apps/<name>/` 顶层目录
  - 引入敏感域代码（auth / payment / file upload / outbound HTTP / crypto / PII 处理）
  - 记录产生硬不变量的 decision（"代码层面必须满足 X"、"禁止 Y"）
  - 引入新语言 / 新 runtime 依赖
  - 发现某类 bug 反复出现、值得用规则锁死
  如果触发，**先和用户确认扩展建议再落笔**，然后在 review-policy.md 的变更日志里追加一条。合入前兜底跑一次 `/review-policy-sync`。

### 外部参考项目

文档中有些 decision / research 引用了外部非公开项目的架构分析（例如 `docs/07-references/research/` 下的调研、`.docs/` 下的框架对比）。这些外部项目的源码**不在本 monorepo 内**，其他协作者本地也没有。

- **Agent（Claude）**：如果你在阅读文档时发现引用了外部参考项目的实现细节，想看具体源码但找不到，直接询问技术负责人
- **其他团队成员**：写代码时如果遇到文档里提到的外部参考实现、想了解细节，去找技术负责人问

### 绝对不做的

- 不要在没有读完相关文档的情况下就开始写代码
- 不要跳过影响分析直接提交文档变更
- 不要创建没有 frontmatter 的文档
- 不要复用已废弃的 Feature/Decision 编号
- 不要手动编辑 `docs/views/` 目录下的文件（它们是自动生成的）
- 不要删除文档，只能将状态改为 `deprecated` 或 `archived`
- 不要图快而走捷径——慢即是快

## Skills

项目内置了以下 skills（`.claude/skills/`），会根据对话内容自动触发：

| Skill | 触发场景 | 做什么 |
|---|---|---|
| `/new-decision` | 讨论收敛出结论时 | 创建决策记录、填充内容、更新 REGISTRY |
| `/new-feature` | 需要创建新功能时 | 创建 feature spec 及相关域文档、更新 REGISTRY |
| `/docs-sync` | 文档被修改后 / PR 创建前 | 影响分析、下游一致性检查、REGISTRY 完备性检查、顶层文档对齐检查、全局校验 |
| `/context-load` | 要开始处理某个 feature/模块时 | 加载完整上下文、输出状态摘要和工作建议 |

## Worktree PR 前必做

在 worktree 分支创建 PR 合入 main 之前，**必须**完成以下步骤：

1. **`bun docs:check` 零 error 零 warning** — pre-commit hook 已自动拦，但建议 PR 前先手动跑一遍确认
2. **新增文档已在 INDEX.md 登记** — 每个域目录的 INDEX.md 是该域的导航入口，新增 `.md` 文件必须在最近的 INDEX.md 里出现
3. **新增 Feature / Decision 已在 REGISTRY.md 登记** — `bun docs:new` 会自动登记，但手动创建的必须自行补充；`bun docs:check` 会检测 REGISTRY 缺失和 status 不一致
4. **顶层文档是否需要同步更新** — 检查以下文件是否因为你的变更而变得 stale：
   - `docs/04-technical/architecture.md` — 服务拓扑、MQ topic、合约表
   - `docs/04-technical/data-model.md` — schema 变更
   - `docs/02-product/roadmap.md` — 当前 focus / 阶段交付物
   - `HUMAN.md` — 文件链接是否仍然解析
5. **运行 `/docs-sync`** — 自动做影响分析 + 完备性检查 + 顶层对齐检查

不确定要不要更新哪些？跑 `/docs-sync` 让它告诉你。

## Commit 纪律

在分支上开发时，commit 的节奏很重要——太碎太频繁会淹没 git log 和 CodeRabbit review，完全不 commit 又有丢工作的风险。

### 原则

- **一个 commit = 一个可描述的完整交付**。能用一句话说清楚"做了什么"才 commit。如果只能说"改了一半"或"调了个格式"，继续做，不要 commit。
- **做完一个相对完整的功能模块就 commit**。例如："story-svc 的 user domain CRUD + auth middleware 全部跑通"是一个合适的 commit；"加了一个文件"不是。
- **宁可 commit 少一点、每个 commit 大一点，也不要一堆原子 commit**。CodeRabbit 按 push 触发 incremental review，每次 push 都触发一轮——频繁的小 commit + push 会产生大量碎片 review。

### 什么时候该 commit

- 一个 domain / module 的 CRUD + 路由 + 测试全部跑通
- 一组相关文档写完 + `bun docs:check` 通过
- 一个完整的重构完成（编译通过 + 现有测试通过）
- 一个 spike / POC 出结果（不管成功失败都值得记录）

### 什么时候不该 commit

- 只改了一行 import 或一个 typo（攒到下一个功能性 commit 一起带进去）
- 代码写到一半、编译都没通过
- 只跑了 `bun install` 或只改了 config 文件（除非这本身就是一个独立的 infra 变更）

### 和 push 的关系

commit 是本地的，push 才触发 CodeRabbit。可以本地攒几个 commit 再一起 push。但如果分支上只有你一个人在写（worktree 场景），不需要频繁 push——做完一个里程碑再 push + 开 PR。

### 多轮 review 修复：尽量 amend，不要叠 commit

当外部 reviewer（codex / CodeRabbit / 人类）给出多轮反馈、你在**同一个逻辑 commit 的基础上**反复修改时，**amend 到那个 commit**，不要为每轮 review 单独开 commit。

- **原则**：一个逻辑交付 = 一个 commit。"第一版 + 修 review → 合并成一个 commit"，不是"初版 + 10 轮 review fix"=11 个 commit
- **怎么做**：
  - 只要 commit **还没 push**（或只 push 到你自己的 worktree 分支还没开 PR）：直接 `git commit --amend --no-edit` 把最新改动合进上一个 commit
  - 如果多轮修改跨越多个 commit（比如 R1-R5 在 commit A，R6-R10 在 commit B）：review 完一整块再一次 amend，不要每轮都 amend（那样也会产生一堆 reflog 污染）
  - 如果已经 push 并开了 PR：评估是否值得 `git rebase -i + force push` 压缩。短期 review 循环内可以力推清理；如果 CodeRabbit 已经 review 过且 reviewer 在引用具体 commit，就保留 history
- **反模式**：连续 10 轮 `fix: codex review round N — ...` 的 commit，把 PR 的 git log 淹没，也让 CodeRabbit 的 incremental review 产生噪音
- **触发时机**：Claude 帮你循环跑 codex review 时，每轮结束应该 `git commit --amend`，不是新开 commit。循环结束后再 push

这条规则和上面"一个 commit = 一个可描述的完整交付"是互补的：每个 commit 应该描述**最终交付的东西**，而不是**你到达那里的过程**。review 修复是过程，不是交付。

## 常用命令

```bash
bun docs:new decision "标题" # 创建新决策记录
bun docs:new feature "标题"  # 创建新 feature（可加 --with-design --with-test）
bun docs:check               # 全局一致性校验
bun docs:impact <file>       # 变更影响分析
bun docs:graph               # 构建 wikilink 依赖图
bun docs:views               # 生成 views/
bun docs:rename <old> <new>  # 重命名文档并更新引用
bun hooks:install            # 安装 pre-commit hook
```

## 目录结构

```
docs/
├── INDEX.md                    # 全局导航
├── REGISTRY.md                 # Feature/Decision ID 分配表
├── 00-philosophy/              # 产研协作哲学
├── 01-decisions/               # 决策记录（跨域）
├── 02-product/                 # 产品文档
├── 03-design/                  # 设计文档
├── 04-technical/               # 技术文档
├── 05-testing/                 # 测试文档
├── 06-templates/               # 文档模板
├── 07-references/              # 参考资料
└── views/                      # 自动生成（.gitignore）

scripts/                        # 文档工具链

.claude/
├── skills/                     # Claude Code skills（对话自动触发）
│   ├── new-decision/
│   ├── new-feature/
│   ├── docs-sync/
│   └── context-load/
└── agents/                     # Subagent 定义
```
