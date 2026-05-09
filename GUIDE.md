# 操作指南 · 把元模板套到你的新项目上

> 这份文档按时间顺序写。从上到下读，照做就行。
> 总耗时：阶段 0 约 30–60 分钟（人 + Claude），阶段 1 约 5–10 分钟（runner 自动），阶段 2 约 6–10 小时（runner 通宵），阶段 3 约 20–40 分钟（人 review）。

---

## 0. 前置要求

```
□ Claude Code CLI ≥ 2.1.116（先 `claude --version` 确认；2026-04-20 版本修了三个降智 bug）
□ 你已经能跑 `claude --model claude-opus-4-7 -p "hello"` 并拿到回应
□ 项目要在 git 仓库里；`git log` 至少有一条 commit（runner 第一轮要读 git log）
□ 项目根有写权限，本机能跑 `caffeinate -dimsu`（macOS）或 `systemd-inhibit`（Linux）
□ 想走云端的话：GitHub 远端 + Pro/Max/Team/Enterprise 资格
```

---

## 阶段 0 · 规划（人 + Claude，30–60 分钟）

> 这阶段**必须人工参与**。规划质量决定后面 8 小时的上限。
> 产出：`CLAUDE.md` + `feature-list.md`，作为 commit 入库。
> 这两个文件之后会被锁住——runner 启动后只允许给 `feature-list.md` 打 `[x]`，不允许新增/修改条目；`CLAUDE.md` 完全只读。

### 步骤 1：把元模板拷过来

```bash
cp -R 8hour-run-cc-template/template/. /path/to/your/project/
cd /path/to/your/project
chmod +x init.sh scripts/runner.sh .claude/hooks/verify-stop-command.sh
```

### 步骤 2：用 Plan Mode 跟 Claude 头脑风暴

打开 Claude Code 交互会话，按 `Shift+Tab` 切到 **plan mode**（这模式下 Claude 只读、不写、纯讨论）。

把 [template/prompts/plan-mode-guide.md](template/prompts/plan-mode-guide.md) 里的引导词贴进去（已经按占位符写好了，你只要把项目相关的那几个 `<...>` 替换成你的真实情况就行）。

来回几轮，目标是让 Claude 输出一份"30–60 分钟一个、3–10 个文件改动、有清晰完成判定"的 feature 分解。

> 这一步可能花 20–40 分钟，**这是值得花的时间**——8 小时是不是白跑就看这。

### 步骤 3：让 Claude 把两份文件正文写出来

仍在 plan mode 里：

```
plan mode > 把刚才确定的 feature 列表用 markdown checkbox 格式写出来，
            ID 用 F<phase>.<seq>，我要复制到 feature-list.md。
            另外把刚才讨论的技术决定和"绝对不能改测试"等约束写到 CLAUDE.md 里。
```

> Plan mode 不会让 Claude 落盘——你需要**手动复制**到 [template/CLAUDE.md](template/CLAUDE.md) 和 [template/feature-list.md](template/feature-list.md) 的占位符位置，覆盖元模板里的样例内容。

### 步骤 4：人工 review 一遍 feature-list.md

看几样东西（这一步看起来废话，但很关键）：

- 有没有 feature 模糊到"实现 Auth 模块"这种该拆没拆
- 有没有依赖错位，比如 F3.2 要用到 F2.4 的 middleware 但 F2.4 排在后面
- e2e 测试在哪？如果一个 feature 里没有 "verify by e2e"，runner 后面的 hook 没东西可验
- 关键的"坑"有没有写明，比如 "F2.3：JWT 必须放 Authorization header，不能放 cookie"

### 步骤 5：把这两个文件作为"合同" commit

```bash
git add CLAUDE.md feature-list.md
git commit -m "plan: feature breakdown for <PROJECT_NAME>"
```

> 这条 commit 是你和 Claude 的**合同** —— 后面 8 小时它干的所有事都基于这份。

### 阶段 0 自检

- [ ] `CLAUDE.md` 里写清"绝对不能改测试""绝对不能改 CLAUDE.md / feature-list.md"等硬约束
- [ ] `feature-list.md` 每条都有唯一 ID（F1.1、F2.3 这种格式）
- [ ] 每条 feature 在你的项目语境下是 30–60 分钟、3–10 个文件改动
- [ ] 每条 feature 都能用一句"完成判定"说清楚（一般是"`pytest tests/e2e/test_<feat>.py` 通过"这种可执行判据）
- [ ] 已 commit

---

## 阶段 1 · 初始化（runner 自动，5–10 分钟）

> 这阶段是 runner **第一次跑**时自动做的，理论上你只要启动一次 runner、看到它产出 `claude-progress.txt` + 初始 commit 就行。
> 产出：`init.sh`（如果元模板里那个不够用，initializer 会改）+ `claude-progress.txt` + 初始 scaffold commit。

### 启动方式

```bash
# 用很小的迭代上限先做一次冒烟，确认 initializer 能跑通
MAX_ITERATIONS=1 ./scripts/runner.sh
```

runner 检测到 `claude-progress.txt` 不存在 → 调用 initializer agent（prompt 在 [template/prompts/initializer-agent.md](template/prompts/initializer-agent.md)）。

initializer 会：

1. 读 `CLAUDE.md` + `feature-list.md` 理解项目
2. 检查/补全 `init.sh`，确保 `bash init.sh` 在干净环境下能 exit 0
3. 创建 `claude-progress.txt`（结构：Current state / Completed features / Failed approaches / Open questions）
4. 搭最小 scaffold（让 init.sh 能跑通就够，**不要实现任何 feature**）
5. 初始 commit：`chore: scaffold project for autonomous build`

### 阶段 1 自检

- [ ] `claude-progress.txt` 已生成，且四段都在
- [ ] `bash init.sh` 在干净环境下退出码 0（试试 `rm -rf .venv && bash init.sh`）
- [ ] `git log --oneline` 至少有 2 条（plan commit + scaffold commit）
- [ ] 没有任何 feature 被实现（feature-list.md 全部是 `[ ]`）

---

## 阶段 2 · 执行（runner 主循环，6–10 小时无人）

> 这阶段就是经典的"通宵跑"。runner 会反复起新的 Claude 进程，每个进程独立、不带历史 context。
> **每次启动整夜跑之前，先在白天用 `MAX_ITERATIONS=5` 验证一轮，绝对不要直接睡前启动。**

### 步骤 1：白天验证一轮（强制）

```bash
MAX_ITERATIONS=5 ./scripts/runner.sh
```

观察这几样东西：

- `claude-progress.txt` 有没有按预期格式被填充（看 Failed approaches 段是不是出现真实失败记录而非空）
- 每次迭代有没有产生 git commit（`git log --oneline | head -10`）
- e2e 测试有没有真的跑（看 `logs/<timestamp>/iter-*.log`）
- 有没有 wrapper 命令绕过权限的迹象（比如 `bash -c "rm -rf ..."` 这种）
- `STALLED.txt` 是否出现（连续 N 轮无 commit）

如果 5 轮里 Claude 完成了 1–3 个 feature 且测试都过 → 可以放心通宵。
如果 STALLED 或者一个 feature 都没完 → **回阶段 0** 重新拆 feature，不要硬上。

### 步骤 2：通宵执行（本地版）

```bash
# 阻止 Mac 休眠
caffeinate -dimsu &
CAFFEINATE_PID=$!

# 关掉桌面通知避免吵醒（可选）
defaults write com.apple.notificationcenterui doNotDisturb -boolean true

# 启动主循环
MAX_ITERATIONS=200 ./scripts/runner.sh > overnight.log 2>&1 &
RUNNER_PID=$!

# 顺手开 remote control，半夜醒了能从手机看
claude /remote-control

echo "Runner PID=$RUNNER_PID  Caffeinate PID=$CAFFEINATE_PID"
```

> Linux 版本把 `caffeinate -dimsu &` 换成 `systemd-inhibit --what=idle:sleep:handle-lid-switch sleep 36000 &` 即可。

### 步骤 2'：通宵执行（云端版，更省心）

如果代码在 GitHub，更推荐：

```bash
git push origin main
claude --remote "Read CLAUDE.md and feature-list.md. Run scripts/runner.sh with MAX_ITERATIONS=200. When done, summarize what was completed and open a PR."
```

云端会克隆当前分支到独立 VM、自动 `--dangerously-skip-permissions`（沙箱兜底）、跑完开 PR。可关电脑、从手机 `/tasks` 查进度。资格要求：Pro/Max/Team/Enterprise。

### runner 内部在每轮做什么（速览）

每一轮 runner 都起一个**全新** `claude -p ...` 进程，给它 [template/prompts/coding-agent.md](template/prompts/coding-agent.md) 的 prompt。这个 prompt 强制它：

1. 跑 `bash init.sh` 恢复环境
2. 读 `claude-progress.txt` 理解上次到哪
3. 跑 `git log --oneline -20` 看最近 commit
4. 端到端验证当前状态没坏（坏了先修，然后退出当轮）
5. 找到 `feature-list.md` 里**第一个未完成**的 feature
6. 用 TDD 写测试 → 实现 → 跑全套测试 → 跑 e2e
7. **只有所有测试通过**才允许：标 `[x]` + 追加 progress + git commit
8. 同一 feature 连续失败 3 次 → 不标完，把失败原因追加到 Failed approaches，退出

退出后 runner 检查：

- 有没有新 commit？没有 → `NO_PROGRESS_COUNT++`
- `NO_PROGRESS_COUNT >= STALL_LIMIT`（默认 3）→ 写 `STALLED.txt` 并停
- 所有 feature 都 `[x]` 了 → 停
- 否则 → 起下一轮

---

## 阶段 3 · 验收（人，20–40 分钟）

早上回来。

### 步骤 1：先把后台进程收掉

```bash
kill $CAFFEINATE_PID 2>/dev/null
defaults write com.apple.notificationcenterui doNotDisturb -boolean false
```

### 步骤 2：看战果

```bash
# 完成了多少
grep "^- \[x\]" feature-list.md | wc -l
grep "^- \[ \]" feature-list.md | wc -l

# 提交了什么
git log --oneline | head -30

# 进度文件全文（重点看 Failed approaches 段）
cat claude-progress.txt

# 有没有 stall
ls -la STALLED.txt 2>/dev/null && echo "⚠ Stalled, review logs" || echo "✓ No stall"

# 自己再跑一遍完整测试
bash init.sh
<your-test-runner>
```

### 步骤 3：决策

按 [reference/acceptance-checklist.md](reference/acceptance-checklist.md) 一条条过，决定：

- **接受**：测试都过、feature 实现合理 → merge
- **修补**：大体方向对、几个细节要改 → 自己改一下，commit 进去
- **重启某些 feature**：某条 feature 实现思路不对 → 把它从 `[x]` 改回 `[ ]`、追加一条 "human revert" 到 progress file 的 Failed approaches、再启 runner

### 步骤 4：记下经验

如果这次有踩坑，把"原因 → 怎么避免"加到你新项目的 `CLAUDE.md` 里（不是这份元模板里）。下次 runner 不会再撞同一面墙。

---

## 出问题怎么救（速查）

| 症状 | 原因 | 处理 |
|---|---|---|
| `STALLED.txt` 出现 | Claude 卡同一个 feature | 看 `claude-progress.txt` 的 Failed approaches，人工把这个 feature 拆成更小的 |
| iteration 跑了但没 commit | hook 阻塞 / 测试一直挂 | 看 `logs/<ts>/iter-N.log` 末尾 |
| Claude 改测试通过 | hook 没生效或 prompt 没读 | 强化 `CLAUDE.md` 的禁令；检查 `verify-stop-*` hook 是不是 chmod +x 了 |
| context 看起来还是炸 | session 没真正重启 | 确认 runner 用的是 `claude -p` 不是 `claude --continue` |
| 进度文件越写越乱 | Claude 自由格式飘了 | 把 progress file 改成严格 schema（甚至 JSON），让 initializer prompt 强约束 |

完整对照表见 [reference/troubleshooting.md](reference/troubleshooting.md)。

---

## 一个常被问到的问题

**能不能让 Claude 自动做阶段 0？**

技术上可以——让 runner 第一次跑时用 `claude -p "Read README.md and generate CLAUDE.md and feature-list.md"`。

但**强烈不推荐**。

阶段 0 的对话过程，本质上是你**主动获取项目内化理解**的过程。8 小时跑完，如果中间出问题，你需要**已经心里有数**才能快速判断哪一步出错了。如果阶段 0 你也外包给 Claude，你只是一个"任务发起人"，不是"工程师"——出问题时你没有 context 修。

阶段 0 永远不能跳过——哪怕你的 feature list 只有 3 行写在白板上。

---

继续阅读：

- 想知道每个文件起什么作用 → [reference/four-phase-timeline.md](reference/four-phase-timeline.md)
- 想搞清 hook 怎么选 → [reference/hook-types-comparison.md](reference/hook-types-comparison.md) + [reference/three-layer-verification.md](reference/three-layer-verification.md)
- 想知道哪些是官方哪些是社区惯例 → [reference/official-vs-community-vs-fabricated.md](reference/official-vs-community-vs-fabricated.md)
- 启动前最后扫一眼 → [reference/pre-run-checklist.md](reference/pre-run-checklist.md)
