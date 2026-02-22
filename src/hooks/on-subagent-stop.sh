#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════
#  SubagentStop Hook — Logs agent completion to monitor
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
last_message=$(echo "$input" | jq -r '.last_assistant_message // ""' 2>/dev/null | head -c 200)
transcript_path=$(echo "$input" | jq -r '.agent_transcript_path // ""' 2>/dev/null)

# Create log entry
timestamp=$(date -u +%Y-%m-%dT%H:%M:%SZ)

jq -n \
    --arg event "stopped" \
    --arg agent_id "$agent_id" \
    --arg agent_type "$agent_type" \
    --arg session_id "$session_id" \
    --arg timestamp "$timestamp" \
    --arg message "$last_message" \
    --arg transcript "$transcript_path" \
    '{
        event: $event,
        agent_id: $agent_id,
        agent_type: $agent_type,
        session_id: $session_id,
        timestamp: $timestamp,
        message: $message,
        transcript: $transcript
    }' >> "$AGENT_LOG"

exit 0
