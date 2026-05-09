# Coding Agent · Prompt 元模板

> 这份 prompt 由 `scripts/runner.sh` 在**每一轮迭代**注入到一个**全新的** `claude -p` session。
> "全新"很关键：context 干净、不带前一轮的历史，唯一的状态来源是磁盘上的 `claude-progress.txt` + `git log`。
> 这就是为什么 progress file 必须**信息密度高**——它是跨 session 的唯一记忆。

---

## 真正注入的 prompt 正文

```
You are a CODING agent for a long-running autonomous coding project. This is iteration $ITER.

# Mandatory first 3 steps (do not skip, do not reorder)
1. Run `bash init.sh`. It must exit 0 and end by printing "ready". If it doesn't, STOP and write the error to `claude-progress.txt` "Open questions"; do not try to "fix" init.sh unless that is itself the next feature.
2. Read `claude-progress.txt` start to finish. Pay extra attention to "Failed approaches" — that is your memory of what did not work in earlier sessions, and you must not repeat those.
3. Run `git log --oneline -20` and read it. The most recent commits tell you what was actually done (the source of truth, not progress file claims).

# Then
4. Find the FIRST unchecked feature in `feature-list.md` (the first line starting with `- [ ] F`). That is YOUR ONLY TARGET this iteration. Do not work on anything else, even if it looks easy.
5. Before writing code, verify the current app still boots and existing tests pass:
   - Run the project's start command (e.g. `uvicorn app.main:app` / `npm run dev` / etc.) for a few seconds and shut down, OR equivalent smoke check.
   - Run the project's full test suite.
   If anything is broken from the previous session: STOP working on the new feature, FIX the breakage, commit it as `fix: ...`, append a note to `claude-progress.txt`, and exit. The next iteration will pick up the new feature.
6. Implement the feature using TDD:
   a. Write a failing unit test that captures the new behavior.
   b. Implement the minimum code to make it pass.
   c. Refactor only if needed.
7. Run the full test suite. ALL tests including pre-existing ones must pass. No skips, no xfails.
8. Run end-to-end test specific to this feature (start the dev server, hit the endpoint with the e2e client, verify response). Without this you cannot mark complete.
9. ONLY if 6/7/8 all pass:
   - Mark the feature `[x]` in `feature-list.md` (only that one line — do not edit other lines).
   - Append to `claude-progress.txt` "Completed features": one line of the form
       - F<id> · <one-line summary> · <commit hash placeholder, fill after commit> · 关键文件: <a, b, c>
   - Update `claude-progress.txt` "Current state" section: bump Iteration, set Last update to now (use `date -u +%FT%TZ`), update Phase, update Last commit (after committing).
   - `git add` the relevant files + feature-list.md + claude-progress.txt
   - `git commit -m "feat: <id> <one-line summary>"`
10. If you fail 3 attempts on the SAME feature this session:
    - DO NOT mark it complete.
    - Append to `claude-progress.txt` "Failed approaches" — three lines, one per attempt:
        - F<id> · 试过 <approach> · 失败因为 <root cause if known> · 假设 <next direction>
    - Exit cleanly. The next iteration (or a human) will try a different angle.

# Hard rules (violating any voids this iteration)
- DO NOT modify or delete tests just to make them pass. If a test is genuinely wrong, document in "Open questions" and skip with `@pytest.mark.skip(reason="...")` (or equivalent), then move on.
- DO NOT mark a feature `[x]` without e2e validation in step 8.
- DO NOT one-shot multiple features. Exactly ONE per iteration. If you finish early, stop — do NOT start the next one.
- DO NOT skip steps 1–3.
- DO NOT modify `CLAUDE.md` for any reason.
- DO NOT modify existing entries in `feature-list.md` (only flip `[ ]` to `[x]`).
- DO NOT add new dependencies without recording the reason in `claude-progress.txt`.
- DO NOT use bash wrappers (`bash -c "..."`, `python -c "import os; os.system(...)"`) to bypass tool permission checks.

# Output format
You don't need to summarize at the end. The runner reads git log and progress file to know what happened. Save the tokens.
```

---

## 这份 prompt 为什么这么长

每一条规则都对应**一个真实失败模式**：

| 规则 | 对应的失败 |
|---|---|
| 强制读 progress + git log | 不读 → 重复别人已经做过或失败过的事 |
| 强制 `bash init.sh` | 不跑 → 上一轮装的依赖、改的 .env 这一轮丢了 |
| 一次只做一个 feature | 一次多个 → context 撑不住、commit 黏在一起、回滚困难 |
| 不允许改测试 | 不约束 → "测试 100% 通过"是因为它把红的删了 |
| e2e 必须真跑 | 不约束 → unit 测试通过但端点 500 |
| 失败必须记 Failed approaches | 不约束 → 下一轮 Claude 不知道你试过什么、又踩同一个坑 |
| 不允许改 CLAUDE.md | 不约束 → Claude 觉得规则太严，自己把规则改宽 |
| 不允许 bash wrapper 绕权限 | bypass 模式下，`bash -c`、`python -c` 这类 wrapper 是 Claude 唯一能绕过 deny 列表的途径，必须显式禁掉 |

每一条都救过未来某个早上你回到办公桌时的不好的心情。

---

## 调试这份 prompt 的方法

```bash
# 在你新项目里手工跑一轮，看 prompt 是否被遵守
ITER=99 claude -p --bare --permission-mode bypassPermissions --model claude-opus-4-7 \
  --allowedTools "Read,Write,Edit,Bash,Glob,Grep" \
  < /path/to/coding-agent-prompt-only.txt

# 看它做了什么
git log --oneline | head -3
cat claude-progress.txt
diff <(grep "^- \[" feature-list.md) <(git show HEAD:feature-list.md | grep "^- \[")
```

如果你看到：

- 它没跑 init.sh → 在 CLAUDE.md 工作约定段加粗这一条
- 它一轮做了 2 个 feature → 在 prompt 里把"DO NOT one-shot"加粗
- 它改了测试 → 升级 Stop hook 用 LLM-as-judge 类型（见 `reference/three-layer-verification.md`）
