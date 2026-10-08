# dotfiles

个人配置文件。通过软链接安装，在仓库里改动会立即生效。

```bash
git clone https://github.com/rookiewu417/dotfiles ~/dotfiles
~/dotfiles/install.sh
```

`install.sh` 可以重复运行，结果不变；被替换的文件会先备份到 `~/.claude/backups/`。

## 内容

| 路径 | 安装到 | 说明 |
|---|---|---|
| `claude/statusline.sh` | `~/.claude/statusline.sh` | Claude Code 状态栏：模型 · effort · 目录 · 分支，以及上下文 / 5 小时 / 周额度进度条和提示词缓存倒计时。依赖 `jq`。 |
| `claude/subagent-statusline.sh` | `~/.claude/subagent-statusline.sh` | agent 面板里每个 subagent 一行：名字 · 模型 · effort、上下文进度条、当前进展。依赖 `jq`。 |
| `claude/notify.sh` | `~/.claude/notify.sh` | Claude 完成或需要你操作时弹 Windows 通知（仅 WSL，其他环境自动跳过）。 |

安装脚本还会把 `statusLine`、`subagentStatusLine` 和 `hooks`（Stop / Notification，仅 WSL）配置合并进 `~/.claude/settings.json`，不影响其他配置项。

## 状态栏

```
Opus 5.5 · high │ ~/proj  main
ctx █████░░░░░ 52% 104k/200k │ 5h ████████░░ 83% ↻1h42m │ 7d ████░░░░░░ 41% ↻3d04h │ cache 42m 91%
```

- **ctx**：上下文窗口占用，后面是已用 / 总量 token 数。低于 50% 灰绿，50–80% 土黄，80% 以上暗红。
- **5h / 7d**：claude.ai 订阅的 5 小时额度和周额度，`↻` 后面是距离重置的时间。低于 50% 灰蓝，50–80% 灰紫，80% 以上暗玫红。会话收到第一次回复前，或者用 API key 登录时，显示 `--`。
- **cache**：提示词缓存还剩多久过期（少于 5 分钟变黄），后面是本会话的缓存命中率。`cold` 表示缓存已过期，下一次请求会把整段上下文重新写入缓存。

状态栏在每次收到回复、`/compact`、额度重置、缓存过期时刷新，另外每 30 秒定时刷新一次。

额度数据：Claude Code 传进来的 `rate_limits` 只在收到 API 响应时更新，会话空闲时不会变。所以脚本在后台每 60 秒用本机登录凭据（`~/.claude/.credentials.json`）查一次 `/usage` 同款接口，缓存在 `~/.cache/claude-statusline/usage.json`，多个会话共用。缓存超过 10 分钟没更新（比如 token 过期），就退回用 Claude Code 传进来的数据。这个接口没有公开文档，将来可能变动。

用模拟输入测试：

```bash
echo '{"model":{"display_name":"Opus"},"context_window":{"used_percentage":25}}' | claude/statusline.sh
```

## Subagent 状态栏

主状态栏只能拿到主会话的模型和 effort：Claude Code 传给它的数据里没有「当前正在查看哪个 subagent」，切换视图也不会让它刷新，插件 API 同样拿不到。所以 subagent 自己的模型和 effort 显示在 agent 面板它那一行里：

```
Explore · Haiku 4.5 · low │ ctx ██░░░░░░░░ 23% 46k │ 查找所有调用 statusline 的地方…
✓ reviewer · Opus 5.5 · xhigh │ ctx ██████░░░░ 61% 612k │ Review diff
```

`✓` 已完成，`✗` 失败或被终止；模型还没确定时显示 `…`；effort 是数字时表示思考 token 预算。颜色和主状态栏一致，最后的进展描述按面板宽度截断。

## 完成提醒

在 WSL 里弹 Windows 原生通知，发送方显示为「Claude Code」，图标是安装时从 claude.ai 下载的官方图标（下载失败时用仓库里的 `claude/claude-code-icon.png`）。`install.sh` 会在 `HKCU\Software\Classes\AppUserModelId\ClaudeCode.Notify` 注册这个应用名，并把图标复制到 `%LOCALAPPDATA%\ClaudeCode\`，不需要管理员权限。想换图标就直接替换 `%LOCALAPPDATA%\ClaudeCode\icon.png`。

- **Stop**：Claude 回复完成时，标题「Claude 已完成 · 项目名」，内容是回复开头。
- **Notification**：需要批准权限、回答问题时，标题「Claude 需要你 · 项目名」。

钩子以 `async` 方式运行，不会拖慢 Claude Code。测试：

```bash
echo '{"hook_event_name":"Stop","cwd":"'$PWD'","last_assistant_message":"测试"}' | claude/notify.sh
```

## 许可证

MIT
