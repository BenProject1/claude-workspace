#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════
#  SubagentStart Hook — Logs agent spawn to monitor
#  Part of Claude Workspace (cw)
# ═══════════════════════════════════════════════════════════════════
set -uo pipefail

AGENT_LOG="$HOME/.cw/logs/agents.jsonl"
mkdir -p "$(dirname "$AGENT_LOG")"

# Read JSON from stdin
input=$(cat)

# Extract fields safely
agent_id=$(echo "$input" | jq -r '.agent_id // "unknown"' 2>/dev/null)
agent_type=$(echo "$input" | jq -r '.agent_type // "unknown"' 2>/dev/null)
session_id=$(echo "$input" | jq -r '.session_id // ""' 2>/dev/null)
cwd=$(echo "$input" | jq -r '.cwd // ""' 2>/dev/null)

# Create log entry
timestamp=$(date -u +%Y-%m-%dT%H:%M:%SZ)

jq -n \
    --arg event "started" \
    --arg agent_id "$agent_id" \
    --arg agent_type "$agent_type" \
    --arg session_id "$session_id" \
    --arg cwd "$cwd" \
    --arg timestamp "$timestamp" \
    --arg description "" \
    '{
        event: $event,
        agent_id: $agent_id,
        agent_type: $agent_type,
        session_id: $session_id,
        cwd: $cwd,
        timestamp: $timestamp,
        description: $description
    }' >> "$AGENT_LOG"

exit 0
