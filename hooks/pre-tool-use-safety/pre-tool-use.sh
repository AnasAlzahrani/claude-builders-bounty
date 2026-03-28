#!/usr/bin/env bash
# Claude Code Pre-Tool-Use Safety Hook
# Blocks destructive bash commands before execution
# Install: cp pre-tool-use.sh ~/.claude/hooks/ && chmod +x ~/.claude/hooks/pre-tool-use.sh

set -euo pipefail

LOGFILE="${HOME}/.claude/hooks/blocked.log"
mkdir -p "$(dirname "$LOGFILE")"

# Read the tool use from stdin (JSON)
INPUT=$(cat)

# Extract tool name and command
TOOL_NAME=$(echo "$INPUT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('tool_name',''))" 2>/dev/null || echo "")
COMMAND=$(echo "$INPUT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('tool_input',{}).get('command',''))" 2>/dev/null || echo "")

# Only check bash/shell tool calls
if [[ "$TOOL_NAME" != *"bash"* && "$TOOL_NAME" != *"shell"* && "$TOOL_NAME" != *"execute"* ]]; then
    echo '{"decision": "allow"}'
    exit 0
fi

# Destructive patterns to block
BLOCKED_PATTERNS=(
    'rm -rf /'
    'rm -rf ~'
    'rm -rf \*'
    'rm -rf \.'
    'DROP TABLE'
    'DROP DATABASE'
    'TRUNCATE TABLE'
    'TRUNCATE '
    'git push --force'
    'git push -f '
    'git push origin --force'
    'chmod -R 777 /'
    'mkfs\.'
    'dd if=/dev/zero'
    '> /dev/sda'
)

# DELETE FROM without WHERE clause
DELETE_NO_WHERE='DELETE FROM [a-zA-Z_]+ *;'

BLOCKED=false
REASON=""

for pattern in "${BLOCKED_PATTERNS[@]}"; do
    if echo "$COMMAND" | grep -qiE "$pattern"; then
        BLOCKED=true
        REASON="Matched blocked pattern: $pattern"
        break
    fi
done

# Check DELETE without WHERE
if [[ "$BLOCKED" == "false" ]] && echo "$COMMAND" | grep -qiE "$DELETE_NO_WHERE"; then
    BLOCKED=true
    REASON="DELETE FROM without WHERE clause"
fi

if [[ "$BLOCKED" == "true" ]]; then
    # Log the blocked attempt
    echo "[$(date -u +%Y-%m-%dT%H:%M:%SZ)] BLOCKED | project=$(pwd) | command=$COMMAND | reason=$REASON" >> "$LOGFILE"
    
    # Return block decision with explanation
    echo "{\"decision\": \"block\", \"message\": \"BLOCKED by safety hook: $REASON. This command was prevented from executing because it matches a destructive pattern. The attempt has been logged.\"}"
    exit 0
fi

echo '{"decision": "allow"}'
