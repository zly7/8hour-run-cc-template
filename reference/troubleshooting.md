# 故障处理对照 · 症状 → 原因 → 处理

> 早上回来发现不对劲？查这张表。

## 一、阶段 0 / 阶段 1 阶段的故障

| 症状 | 可能原因 | 处理 |
|---|---|---|
| Plan mode 里 Claude 拆出来的 feature 颗粒度都很大 | 引导词没说"30–60 分钟一个" | 把 [template/prompts/plan-mode-guide.md](../template/prompts/plan-mode-guide.md) 里那一行加粗强调；或直接告诉它"上一份草稿 F2 拆得太粗，按子端点拆开" |
| Plan mode 里 Claude 总是替你做决定不反问 | 没明确说"反过来问我" | 在引导词里加："拆 feature 时如果某条不够清楚，请反过来问我，不要替我做关键判断" |
| initializer 跑完没产生 `claude-progress.txt` | initializer prompt 被截断 / Claude 走神 | 看 `logs/<ts>/init.log` 末尾；如果是 prompt 截断，检查 runner.sh 里的 `extract_initializer_prompt` 是否抽对了 ``` 围栏 |
| `bash init.sh` 在干净仓库下 exit 非 0 | 初始模板 init.sh 没改成你项目的栈 | 手动按 [template/init.sh](../template/init.sh) 顶部注释挑一个分支改 |
| initializer 把 F1.1 也实现了 | initializer prompt 不够强 | 在 prompt 里加粗 "Resist the urge. Do NOT implement any feature."（其实模板已经写了，看你的 prompts/initializer-agent.md 是否被改了） |

## 二、阶段 2 主循环的故障

| 症状 | 可能原因 | 处理 |
|---|---|---|
| `STALLED.txt` 出现 | Claude 卡同一个 feature 连续 3 轮没 commit | 1) 看 `claude-progress.txt` 的 Failed approaches 段，看它试过什么 2) 把这个 feature 拆成更小的 3) 把对应行从 `[ ]` 改成更细的子条目（这是少数允许人工编辑 feature-list.md 的场景） 4) 重启 runner |
| iteration 跑了但没新 commit | hook 阻塞 / 测试一直挂 / Claude 觉得环境坏了在修 | 看 `logs/<ts>/iter-N.log` 末尾。如果是 hook 阻塞会有 stderr 输出。如果是 Claude 一直在 fix 上一轮的问题，看 git log 是否有 `fix:` commit |
| Claude 改测试让它通过 | hook 没生效 / Stop hook 漏过了反作弊 | 1) `chmod +x .claude/hooks/verify-stop-command.sh`（最常见） 2) 升级到 LLM-as-judge 或 agent 类型 hook 3) `git diff <stale_commit>..HEAD -- tests/` 看它改了哪些测试，决定 revert 哪些 commit |
| context 看起来还是炸（Claude 忘了规则） | session 没真正重启 / progress file 太长 | 1) 确认 runner 用 `claude -p` 不是 `claude --continue` 2) progress file > 10KB 时把 Completed features 段裁剪只保留最近 20 条，老的搬到 `claude-progress-archive.txt` |
| Claude 一轮做了 2 个 feature | prompt 强度不够 / Claude 想"多干点表现好" | 在 [template/prompts/coding-agent.md](../template/prompts/coding-agent.md) 的 "DO NOT one-shot multiple features" 那条加粗+前置 |
| 进度文件越写越乱（不按 schema） | Claude 自由格式飘了 | 把 progress file 改成严格 JSON schema，让 initializer 起手就用 JSON；或者加 PreToolUse hook 校验追加格式 |
| Claude 用 wrapper 命令绕过权限 | `permissions.allow` 太松 / 没 deny 危险模式 | 在 settings.json 的 `permissions.deny` 里加 `Bash(bash -c *)`、`Bash(python -c *)`、`Bash(sh -c *)` |
| Claude 一直在 fix 而不推进 | 上一轮留下了破坏（坏 commit 进了 main） | 1) 找到坏的 commit `git log` 2) `git revert <hash>` 3) 再启 runner |
| init.sh 跑超时 | 装依赖太慢（npm install 完整跑） | 1) 用缓存：`npm ci`（要先 push lockfile） 2) 把可选依赖去掉 3) 把 init.sh timeout 从默认拉高 |
| 看到 `claude` 命令本身崩了 | API 限速 / 网络抖 | 1) 看 stderr 是否有 429 2) 调高 `ITER_SLEEP` 3) 长跑里偶发崩没事，runner 下一轮会重起 |
| feature-list.md 里出现了新条目 | Claude 偷加 feature | hook 没拦住——加上 [hook-types-comparison.md](hook-types-comparison.md) 末尾那个 PreToolUse 锁条 |

## 三、阶段 3 验收阶段的故障

| 症状 | 可能原因 | 处理 |
|---|---|---|
| 早上来一看 `[x]` 都打了，但跑测试一堆挂 | hook 没生效（最大概率） | `ls -la .claude/hooks/` 看权限；下次跑前先白天验证 5 轮再通宵 |
| `claude-progress.txt` 的 "Completed features" 和 git log 对不上 | Claude 报了实际没做的 / commit 失败但它没察觉 | 以 git log 为准。`git diff feature-list.md` 看哪些 `[x]` 在最近一次 commit 里出现，对照才是真完成的 |
| 测试覆盖率突然降低 | Claude 加了代码但没加测试 | hook 没强制覆盖率要求；把 `pytest --cov-fail-under=80` 加到 `verify-stop-command.sh` |
| feature 实现"对"但风格和项目不匹配 | CLAUDE.md 没说项目代码风格偏好 | 把"使用 X 风格""避免 Y 模式"加到 CLAUDE.md 的"项目特定坑位"段，下次能避免 |

## 四、通用排查路径

按这个顺序排查会更快：

```
1. cat STALLED.txt         (有就先看这个)
2. ls logs/                (找最新的目录)
3. tail -100 logs/<ts>/iter-<N>.log    (看最后一轮在干什么)
4. cat claude-progress.txt | sed -n '/Failed approaches/,/Open questions/p'
5. git log --oneline | head -30        (对比哪些是真 commit 了)
6. git diff <stale_commit>..HEAD -- tests/    (它有没有偷改测试)
7. ls -la .claude/hooks/   (hook 文件权限)
```

## 五、不要做的事

- ❌ 看到 STALLED 直接重启 runner，不看 Failed approaches —— 你只是在重复之前的失败
- ❌ 看到 Claude 改测试，把 commit 直接 force-push 删除 —— 留着，作为下次升级 hook 的证据
- ❌ 一晚被 STALLED 后，第二晚不调 feature 颗粒度直接再启 —— 同样的 feature list 同样会卡
- ❌ 在阶段 2 中途登进去和 Claude 对话 —— 你看到的 session 是 runner 当前正在用的，会污染状态
