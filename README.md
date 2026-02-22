# Claude Workspace (cw)

Multi-instance Claude Code workspace with real-time sub-agent monitoring.

## Features

- **Multi-Claude layout** — Run 1, 2, or 3 Claude Code instances side by side in tmux
- **Real-time agent monitor** — See sub-agents spawn and complete as Claude works
- **Project selector** — Pick from local projects or clone from GitHub
- **Session management** — Resume, kill, or create new workspaces
- **Secure** — Input sanitization, safe path resolution, no secrets stored

## Installation

```bash
# 1. Install dependencies
brew install tmux fzf jq gh

# 2. Clone the repo
git clone https://github.com/BenProject1/claude-workspace.git

# 3. Run the installer
./install.sh
```

## Usage

```bash
cw                    # Interactive menu
cw ~/my-project       # Quick open a project
cw resume             # Resume an existing session
cw kill               # Close all sessions
cw config             # Edit configuration
cw help               # Show help
```

## Tmux Navigation

| Shortcut | Action |
|----------|--------|
| `Ctrl+b` then arrow keys | Switch between panes |
| `Ctrl+b` then `z` | Zoom/unzoom a pane |
| `Ctrl+b` then `d` | Detach session (keeps running) |
| `Ctrl+b` then `[` | Scroll mode |

## Layouts

**Solo (1 Claude)**
```
┌──────────────────────────┐
│       Claude #1          │
├──────────────────────────┤
│     Agent Monitor        │
└──────────────────────────┘
```

**Duo (2 Claude)**
```
┌─────────────┬────────────┐
│  Claude #1  │ Claude #2  │
├─────────────┴────────────┤
│      Agent Monitor       │
└──────────────────────────┘
```

**Trio (3 Claude)**
```
┌──────────┬───────────────┐
│Claude #1 │               │
├──────────┤   Claude #3   │
│Claude #2 │               │
├──────────┴───────────────┤
│      Agent Monitor       │
└──────────────────────────┘
```

## Configuration

Edit `~/.cw/config.json`:

```json
{
  "scan_dirs": ["~/Desktop", "~/Projects"],
  "clone_dir": "~/Projects",
  "github_accounts": ["BenProject1"],
  "default_layout": 1,
  "monitor_height": 12
}
```

## How Agent Monitoring Works

Claude Workspace uses Claude Code's hook system:
- **SubagentStart** hook fires when Claude spawns a sub-agent
- **SubagentStop** hook fires when a sub-agent completes
- Events are logged to `~/.cw/logs/agents.jsonl`
- The monitor pane reads this log in real-time

## License

MIT
