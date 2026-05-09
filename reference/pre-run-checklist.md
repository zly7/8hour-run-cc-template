# 跑前自查清单

> 通宵启动前最后一遍。打勾打不全就别启动——你早上的心情值这 5 分钟。

## 环境

- [ ] `claude --version` 显示 ≥ 2.1.116（4 月 20 日修了三个降智 bug，更早的版本质量不稳）
- [ ] 能跑 `claude --model claude-opus-4-7 -p "hello"` 拿到回应
- [ ] 项目根有 `.git` 目录、`git log --oneline | head -1` 有输出
- [ ] macOS 能跑 `caffeinate -dimsu`，或 Linux 能跑 `systemd-inhibit`
- [ ] 网络稳定（不要在跑 VPN 来回断线的环境下启动）

## 阶段 0 产物

- [ ] `CLAUDE.md` 已存在、已 commit、内容是阶段 0 真讨论出来的，不是元模板原样
- [ ] `CLAUDE.md` 里写清"绝对不能改测试""绝对不能改 CLAUDE.md / feature-list.md"等硬约束
- [ ] `CLAUDE.md` 里"项目特定坑位"段至少有 3 条（少于 3 条说明阶段 0 没花够时间）
- [ ] `feature-list.md` 已存在、已 commit
- [ ] `feature-list.md` 每条都有唯一 ID（F1.1、F2.3 这种格式）
- [ ] `feature-list.md` 最大那条目测 ≤ 60 分钟，最小那条 ≥ 15 分钟
- [ ] 每条 feature 都有"完成判定"，能让你在凌晨 3 点判（或机器判）

## 阶段 1 产物

- [ ] `bash init.sh` 在干净状态下 exit 0、末尾打印 "ready"
- [ ] `claude-progress.txt` 已存在、四段（Current state / Completed / Failed / Open）都在
- [ ] `git log --oneline` 至少有 2 条（plan commit + scaffold commit）

## hook & 权限

- [ ] `~/.claude/settings.json` 或项目级 `.claude/settings.json` 里 `defaultMode` 是 `bypassPermissions`（长跑默认）
- [ ] `.claude/hooks/verify-stop-command.sh` 已 `chmod +x`
- [ ] 如果用了 prompt / agent 类型 hook，settings.json 里那段 JSON 合法（`jq . .claude/settings.json` 不报错）
- [ ] `permissions.deny` 已包含：`Edit(CLAUDE.md)` / `Bash(git push --force *)` / `Bash(bash -c *)` / `Bash(python -c *)` / `Bash(sudo *)` / `Edit(~/.ssh/**)`（bypass 模式下这是**唯一硬护栏**，缺一条就是一个洞）
- [ ] 如果跑 `claude --remote`（云端），bypass + 远端 sandbox 是更安全的组合；本地裸跑请额外把项目放到独立 worktree 或 docker 容器里跑

## 验证（强制）

- [ ] 已跑过 `MAX_ITERATIONS=5 ./scripts/runner.sh` 一轮冒烟
- [ ] 冒烟里 Claude 完成了 1–3 个 feature 且全套测试通过
- [ ] 冒烟没出现 `STALLED.txt`
- [ ] 冒烟里没看到 Claude 改测试 / 偷加 skip / 一轮做多个 feature 的迹象
- [ ] 冒烟产生的 commit 你都看过，确认内容合理（不是 `feat: F1.1 ✅` 这种空 commit）

## 启动准备

- [ ] 已开 `caffeinate -dimsu &` 或同等命令
- [ ] 已（可选）关桌面通知
- [ ] 已（可选）开 `claude /remote-control`，手机能扫到
- [ ] `MAX_ITERATIONS` 设到合理值（200 是上限，按 feature 数估，留 20% 冗余）
- [ ] 日志会重定向到 `overnight.log` + `logs/<ts>/`，不会刷到屏幕

## 心理准备

- [ ] 我接受"早上回来发现一晚跑了 8 小时只完成 12 个 feature"是合理结果
- [ ] 我接受"Failed approaches 段记了 5 条失败"是好事不是坏事——说明系统没装睡
- [ ] 我接受"STALLED.txt 出现"是系统的诚实，不是 Claude 偷懒
- [ ] 我**不会**在凌晨 4 点醒来登进去和 Claude 对话——那会污染当前 session

---

全部打钩 → 启动：

```bash
caffeinate -dimsu & CAFFEINATE_PID=$!
MAX_ITERATIONS=200 ./scripts/runner.sh > overnight.log 2>&1 &
RUNNER_PID=$!
echo "Runner PID=$RUNNER_PID  Caffeinate PID=$CAFFEINATE_PID"
```

打不齐 → 回去补。最常见漏的是"白天验证 5 轮"那条——别图省事跳过。
