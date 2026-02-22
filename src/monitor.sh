#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════
#  Agent Monitor — Real-time sub-agent activity display
#  Part of Claude Workspace (cw)
# ═══════════════════════════════════════════════════════════════════
set -uo pipefail

CW_DIR="$HOME/.cw"
AGENT_LOG="$CW_DIR/logs/agents.jsonl"

# Colors
R='\033[0m'
B='\033[1m'
DIM='\033[2m'
C1='\033[38;5;75m'    # Blue
C2='\033[38;5;114m'   # Green
C3='\033[38;5;216m'   # Peach/Orange
C4='\033[38;5;183m'   # Purple
C5='\033[38;5;210m'   # Red
CG='\033[38;5;245m'   # Gray
CW='\033[38;5;255m'   # White

# Ensure log file exists
mkdir -p "$(dirname "$AGENT_LOG")"
touch "$AGENT_LOG"

# Track active agents
declare -A ACTIVE_AGENTS

draw_header() {
    local cols
    cols=$(tput cols 2>/dev/null || echo 80)
    local line=""
    for ((i=0; i<cols; i++)); do line+="─"; done

    echo -e "${C1}${line}${R}"
    echo -e "${C1}${B}  AGENT MONITOR${R}  ${CG}│${R}  ${DIM}Sous-agents Claude en temps réel${R}"
    echo -e "${C1}${line}${R}"
}

draw_empty() {
    echo ""
    echo -e "  ${CG}${DIM}En attente de sous-agents...${R}"
    echo -e "  ${CG}${DIM}Les agents apparaîtront ici quand Claude les invoquera${R}"
    echo ""
}

format_duration() {
    local seconds=$1
    if (( seconds < 60 )); then
        echo "${seconds}s"
    elif (( seconds < 3600 )); then
        echo "$((seconds / 60))m $((seconds % 60))s"
    else
        echo "$((seconds / 3600))h $((seconds % 3600 / 60))m"
    fi
}

agent_icon() {
    local agent_type="$1"
    case "$agent_type" in
        Bash)       echo "" ;;
        Explore)    echo "" ;;
        Plan)       echo "" ;;
        general*)   echo "" ;;
        claude*)    echo "" ;;
        *)          echo "" ;;
    esac
}

status_badge() {
    local status="$1"
    case "$status" in
        started)    echo -e "${C3}${B} RUNNING ${R}" ;;
        stopped)    echo -e "${C2}${B} DONE ${R}" ;;
        error)      echo -e "${C5}${B} ERROR ${R}" ;;
        *)          echo -e "${CG} ? ${R}" ;;
    esac
}

render() {
    clear
    draw_header

    local has_agents=false
    local active_count=0
    local done_count=0

    # Parse and display agents from log
    # Collect unique agent entries (latest status per agent_id)
    declare -A agent_data
    declare -a agent_order

    while IFS= read -r line; do
        [[ -z "$line" ]] && continue
        local aid
        aid=$(echo "$line" | jq -r '.agent_id // empty' 2>/dev/null) || continue
        [[ -z "$aid" ]] && continue
        agent_data["$aid"]="$line"
        # Track order of first appearance
        local found=false
        for existing in "${agent_order[@]:-}"; do
            if [[ "$existing" == "$aid" ]]; then
                found=true
                break
            fi
        done
        if [[ "$found" == "false" ]]; then
            agent_order+=("$aid")
        fi
    done < "$AGENT_LOG"

    # Display agents
    for aid in "${agent_order[@]:-}"; do
        [[ -z "${agent_data[$aid]:-}" ]] && continue
        has_agents=true

        local data="${agent_data[$aid]}"
        local event agent_type description timestamp
        event=$(echo "$data" | jq -r '.event // "unknown"')
        agent_type=$(echo "$data" | jq -r '.agent_type // "unknown"')
        description=$(echo "$data" | jq -r '.description // ""' | head -c 60)
        timestamp=$(echo "$data" | jq -r '.timestamp // ""')
        local message
        message=$(echo "$data" | jq -r '.message // ""' | head -c 80)

        local icon
        icon=$(agent_icon "$agent_type")
        local badge
        badge=$(status_badge "$event")

        # Calculate duration if we have timestamps
        local duration_str=""
        if [[ -n "$timestamp" ]]; then
            local now
            now=$(date +%s)
            local start_ts
            start_ts=$(date -j -f "%Y-%m-%dT%H:%M:%S" "${timestamp%Z}" +%s 2>/dev/null || echo "$now")
            local elapsed=$((now - start_ts))
            duration_str=$(format_duration "$elapsed")
        fi

        echo ""
        echo -e "  $icon  ${CW}${B}$agent_type${R}  $badge  ${CG}${duration_str}${R}"

        if [[ -n "$description" ]]; then
            echo -e "     ${DIM}$description${R}"
        fi

        if [[ "$event" == "stopped" && -n "$message" ]]; then
            echo -e "     ${C2}${DIM}$message${R}"
        fi

        case "$event" in
            started) ((active_count++)) ;;
            stopped) ((done_count++)) ;;
        esac
    done

    if [[ "$has_agents" == "false" ]]; then
        draw_empty
    fi

    # Footer stats
    local cols
    cols=$(tput cols 2>/dev/null || echo 80)
    local line=""
    for ((i=0; i<cols; i++)); do line+="─"; done
    echo ""
    echo -e "${C1}${line}${R}"
    echo -e "  ${C3}${B}$active_count${R} ${CG}actifs${R}  ${CG}│${R}  ${C2}${B}$done_count${R} ${CG}terminés${R}  ${CG}│${R}  ${DIM}Ctrl+C pour quitter${R}"
}

# ── Main loop ─────────────────────────────────────────────────────
render

# Watch for changes using filesystem events, fall back to polling
if command -v fswatch &>/dev/null; then
    fswatch -0 "$AGENT_LOG" 2>/dev/null | while read -d "" -r; do
        render
    done
else
    # Poll every 2 seconds
    last_mod=""
    while true; do
        sleep 2
        current_mod=$(stat -f "%m" "$AGENT_LOG" 2>/dev/null || echo "0")
        if [[ "$current_mod" != "$last_mod" ]]; then
            last_mod="$current_mod"
            render
        fi
    done
fi
