# Claude Code Safety Hook

Pre-tool-use hook that blocks destructive bash commands before Claude Code executes them.

## Install (2 commands)

```bash
mkdir -p ~/.claude/hooks
cp pre-tool-use.sh ~/.claude/hooks/ && chmod +x ~/.claude/hooks/pre-tool-use.sh
```

## What It Blocks

| Pattern | Why |
|---------|-----|
| `rm -rf /`, `rm -rf ~`, `rm -rf *` | Recursive deletion of critical paths |
| `DROP TABLE`, `DROP DATABASE` | SQL data destruction |
| `TRUNCATE TABLE` | SQL data wiping |
| `DELETE FROM ... ;` (no WHERE) | Unbounded SQL deletes |
| `git push --force` | Force-pushing (rewrites history) |
| `chmod -R 777 /` | Insecure permission changes |
| `mkfs.*` | Filesystem formatting |
| `dd if=/dev/zero` | Disk wiping |

## How It Works

1. Claude Code calls the hook before executing any bash/shell command
2. The hook checks the command against blocked patterns
3. If matched: blocks execution, logs to `~/.claude/hooks/blocked.log`, tells Claude why
4. If safe: allows execution normally

## Log Format

```
[2026-03-28T19:30:00Z] BLOCKED | project=/home/user/myproject | command=rm -rf / | reason=Matched blocked pattern: rm -rf /
```

## License

MIT
