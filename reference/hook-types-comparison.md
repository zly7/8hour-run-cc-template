# Claude Code Hook 的四种类型 · 怎么选

来源：[code.claude.com/docs/en/hooks](https://code.claude.com/docs/en/hooks)（官方文档）。

## 速查表

| 类型 | 干什么 | 速度 | 成本 | 适合做什么 | 不适合 |
|---|---|---|---|---|---|
| `command` | 跑 bash 脚本 | 毫秒级 | 0（不耗 token） | 确定性检查：测试通过 / lint / tsc / 文件存在 | 语义判断（"它真做完了吗"） |
| `prompt` | 起一次 Haiku 单轮 prompt | 1–3 秒 | 极低（几十 token） | 判断题：意图对不对、有没有偷工减料 | 需要看代码才能判的 |
| `agent` | 起一个 subagent，可用 Read/Grep/Bash 等工具深度核查 | 数秒到 1 分钟 | 中（几千–几万 token） | 复杂语义验证 + 反作弊（grep 看有没有偷加 skip） | 高频触发的场景（贵） |
| `http` / `mcp_tool` | 调远端 webhook / 已有 MCP 服务 | 视情况 | 取决于远端 | 远程策略、跟既有平台联动 | 想要"开箱即用、本地能跑" |

## 长跑场景的推荐配置

按"性价比 → 强度"排：

### 入门：纯 `command`

`Stop` hook 上挂一个 `command` 跑测试。便宜、确定性强、CI 友好。

样例：[template/.claude/hooks/verify-stop-command.sh](../template/.claude/hooks/verify-stop-command.sh)

适合：测试套件本身够强（覆盖率高、e2e 完备），你信任"测试都过"约等于"功能正确"。

### 加强：`command` + `prompt` 串联

两层 hook 在 `Stop` 上排队。第一层 `command` 跑测试（快、便宜），第二层 `prompt` 让 Haiku 判"意图有没有跑偏"（抓 unit 都过但语义错的情况）。

样例：把 [template/.claude/hooks/verify-stop-prompt.json](../template/.claude/hooks/verify-stop-prompt.json) 的 hooks 数组合并进 settings.json，让两个 hook 一前一后。

适合：你担心"测试通过但语义飘"——比如你说"加分页"，它给你加了"排序"，所有测试照过。

### 重武器：`agent` 类型

`Stop` 直接挂 agent 类型，让一个独立 subagent 用工具去看代码、跑测试、grep 反作弊。

样例：[template/.claude/hooks/verify-stop-agent.json](../template/.claude/hooks/verify-stop-agent.json)

适合：高敏任务（涉及生产配置、数据库迁移、安全敏感代码），愿意为高质量验证多花 token。

## hook 协议（共通）

不论哪种类型，反馈机制一致：

| 退出/输出 | 含义 |
|---|---|
| `command` 类型 `exit 0` | 放行 |
| `command` 类型 `exit 2` + stderr 输出 | 阻止当前操作；stderr 内容塞回 Claude context，让它继续修 |
| `prompt` / `agent` 返回 `{"decision":"approve"}` | 放行 |
| `prompt` / `agent` 返回 `{"decision":"block","reason":"..."}` | 阻止；reason 塞回 context |

> 「exit 2 + stderr 反馈给 Claude」 是 Claude Code 官方文档化的协议。你可以放心用。

## 长跑里 hook 触发点选择

| Hook 事件 | 触发时机 | 长跑里典型用法 |
|---|---|---|
| `SessionStart` | 每个 session 起来时 | 检查 `bash init.sh` 是否成功（一道额外保险） |
| `PreToolUse` | Claude 要调工具前 | 锁 `CLAUDE.md` 不让改、锁 `feature-list.md` 不让加新条目（matcher: `Edit\|Write`） |
| `PostToolUse` | 工具调完后 | 语法层快速检查（matcher: `Edit`），让 Claude 边写边发现问题 |
| `Stop` | Claude 想结束 turn 时 | **核心**：跑测试 / LLM 裁判 / subagent 核查 |

## 一个把"feature-list.md 只允许打 [x]"硬约束化的 PreToolUse 例子

如果你不放心 prompt 里的"DO NOT modify existing entries"，可以加这条 PreToolUse hook 让 Claude 想改都改不动：

```json
{
  "PreToolUse": [{
    "matcher": "Edit|Write",
    "hooks": [{
      "type": "command",
      "command": "INPUT=$(cat); FILE=$(echo \"$INPUT\" | jq -r '.tool_input.file_path'); if [[ \"$FILE\" == *CLAUDE.md ]]; then echo 'CLAUDE.md is locked during execution' >&2; exit 2; fi; if [[ \"$FILE\" == *feature-list.md ]]; then NEW=$(echo \"$INPUT\" | jq -r '.tool_input.new_string'); if echo \"$NEW\" | grep -qE '^- \\[ \\]'; then echo 'You can only mark features [x], not add or edit entries' >&2; exit 2; fi; fi; exit 0"
    }]
  }]
}
```

机制：tool input 通过 stdin 传 JSON 给 hook 脚本，脚本 jq 提取 `file_path` 和 `new_string`，发现是 CLAUDE.md / 是 feature-list.md 加新 `[ ]` 条目就 exit 2。

## 注意事项

- **hook 不是 prompt**：CLAUDE.md 的"工作约定"段是给 Claude 看的，hook 是给系统看的。两层各司其职——prompt 不靠谱时 hook 兜底。
- **timeout 要给够**：跑测试的 command hook，timeout 至少 60 秒；agent 类型 timeout 给 120–180 秒。
- **chmod +x**：command 类型的 hook 脚本必须可执行，否则 hook 静默失败、Claude 假装通过。
- **subagent 不继承工具权限**：agent 类型 hook 起的 subagent 默认没有主 session 的工具白名单，要在 prompt 里说清它能用什么工具。

## 参考

- 官方 hook 文档：https://code.claude.com/docs/en/hooks
- "Self-verification loop in 20 minutes"（社区文章，把 3 层验证讲透）：dev.to/shipwithaiio/how-to-build-a-self-verification-loop-in-claude-code-3-layers-20-minutes-m1p
- Anthropic 长跑 harness 文章：https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents
