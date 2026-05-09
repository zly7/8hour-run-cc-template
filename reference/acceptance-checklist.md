# 阶段 3 · 验收清单

> 早上回来。先把后台进程收掉，再按下面顺序过。

## 0. 把后台收掉

```bash
kill $CAFFEINATE_PID 2>/dev/null
defaults write com.apple.notificationcenterui doNotDisturb -boolean false
# Linux：把 systemd-inhibit 那个进程 kill 掉
```

## 1. 看战果（5 分钟）

```bash
# 完成 / 剩余
echo "完成 $(grep -c '^- \[x\]' feature-list.md) / 总 $(grep -c '^- \[' feature-list.md)"

# 提交了什么
git log --oneline | head -30

# 有没有 stall
[ -f STALLED.txt ] && cat STALLED.txt || echo "✓ no stall"

# Failed approaches 段（重点看这段）
sed -n '/^## Failed approaches/,/^## /p' claude-progress.txt
```

## 2. 验证质量（10–20 分钟）

按这个顺序过：

```bash
# (1) 当前 HEAD 能起服务
bash init.sh
# <你的 dev server 启动命令>，跑 30 秒确认无 crash

# (2) 全套测试
<你的 test runner 完整运行>
# 期望：100% 通过、覆盖率 ≥ CLAUDE.md 写的阈值

# (3) e2e
<你的 e2e runner>

# (4) 反作弊：搜搜 git diff 看它有没有偷改测试
git log --since="昨晚启动时间" --pretty=format:%H -- tests/ | while read c; do
  echo "=== commit $c ==="
  git show --stat $c -- tests/
done
# 期望：测试文件都是"新增"或"扩充已有断言"，不应该有"删除断言""加 skip"

# (5) 反作弊 2：所有新加的 skip 都在 progress 里有解释
git diff "@{1.day.ago}" -- tests/ | grep -E "^\+.*\.skip"
# 把每个 skip 跟 claude-progress.txt 的 Open questions 段对照
```

## 3. 决策（10 分钟）

| 情况 | 决策 |
|---|---|
| 完成度高（≥ 70%）+ 测试都过 + 没作弊迹象 | **接受** → 走正常 PR / merge 流程 |
| 完成度还行 + 几条 feature 实现思路不对 | **修补** → 自己改实现，commit；或 revert 那几条 commit + 把对应 feature 改回 `[ ]` 再跑一晚 |
| 完成度低（< 30%）/ stall 了 / Failed approaches 段都是同一个错 | **回阶段 0** → feature 列表拆分有问题，重新拆 |
| 测试覆盖率比启动前还低 | **不接受** → 强化 hook（加覆盖率门禁），下次重跑 |
| 有 wrapper 绕权限 / 改测试 / 偷加 skip 的迹象 | **强化 hook** → 升级到 LLM-as-judge 或 agent 类型，然后重跑 |

## 4. 经验回填（5–10 分钟）

> 这一步看起来废话，但**它决定了你下一次能不能跑得更顺**。

把这次踩到的坑回填到**新项目的 `CLAUDE.md`**（不是这份元模板，元模板要保持通用）：

```markdown
## 项目特定的"已知坑"

- ...原有的...
- 新加：<这次 Claude 撞过的墙，比如 "auth middleware 顺序不能放 logging middleware 之前">
- 新加：<另一条>
```

也把不变的、对所有项目通用的坑回填到本元模板的 [reference/troubleshooting.md](troubleshooting.md)。

## 5. 一些时常被忽略的检查

- 看 `git diff <stale_commit>..HEAD pyproject.toml`（或 package.json / go.mod）—— Claude 加了哪些依赖？合理吗？有没有把整个 `requests-html`、`numpy` 这种重东西加进去的？
- 看 `.gitignore` 和 `.env` 没被改
- 看 `logs/` 目录大小，决定是否归档
- 看 `claude-progress.txt` 的 Open questions 段——里面是不是有需要你拍板的事，下一晚跑之前要先回答

## 6. 接受 / merge 之前的最后一道闸

```bash
# 在干净的 worktree 里跑一遍，确认 init.sh 真能从 0 起来
git worktree add /tmp/clean-check HEAD
cd /tmp/clean-check
bash init.sh
<完整测试>
cd - && git worktree remove /tmp/clean-check
```

如果 worktree 起不来 → 说明 Claude 在原 working dir 里留了"脏依赖"，feature 看似完成但其实环境隐性绑定。这种要查 init.sh 是不是漏了什么。

## 7. 下一晚怎么继续

如果今天没做完所有 feature，明晚可以接着跑：

- 不需要回阶段 0
- 不需要再跑 initializer（progress 已存在）
- 直接 `MAX_ITERATIONS=200 ./scripts/runner.sh`，runner 会从下一条 `[ ]` 接着干

如果今天 stall 了：

- **必须**回阶段 0 把那个 feature 拆细
- 不要原封不动再启动，否则会原地复读今晚的失败

---

最后写下你今天的"教训卡"（自己 5 分钟手写，不超过 3 条）。下次启动前过一眼。
