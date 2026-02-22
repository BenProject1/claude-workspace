#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════
#  Claude Workspace — Installer
# ═══════════════════════════════════════════════════════════════════
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CW_DIR="$HOME/.cw"
BIN_DIR="$HOME/.local/bin"

echo ""
echo "  ┌─────────────────────────────────────────┐"
echo "  │   Claude Workspace — Installation        │"
echo "  └─────────────────────────────────────────┘"
echo ""

# Check dependencies
missing=()
for cmd in tmux fzf jq gh claude; do
    if ! command -v "$cmd" &>/dev/null; then
        missing+=("$cmd")
    fi
done

if [[ ${#missing[@]} -gt 0 ]]; then
    echo "  ⚠ Dépendances manquantes : ${missing[*]}"
    echo "  → brew install ${missing[*]}"
    echo ""
    read -p "  Installer automatiquement ? (o/n) " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Oo]$ ]]; then
        brew install "${missing[@]}"
    else
        echo "  Installation annulée."
        exit 1
    fi
fi

# Create directory structure
echo "  → Création de $CW_DIR..."
mkdir -p "$CW_DIR"/{hooks,logs,sessions,themes}

# Copy files
echo "  → Copie des fichiers..."
cp "$SCRIPT_DIR/src/cw" "$BIN_DIR/cw"
chmod +x "$BIN_DIR/cw"

cp "$SCRIPT_DIR/src/monitor.sh" "$CW_DIR/monitor.sh"
chmod +x "$CW_DIR/monitor.sh"

cp "$SCRIPT_DIR/src/hooks/on-subagent-start.sh" "$CW_DIR/hooks/on-subagent-start.sh"
cp "$SCRIPT_DIR/src/hooks/on-subagent-stop.sh" "$CW_DIR/hooks/on-subagent-stop.sh"
chmod +x "$CW_DIR/hooks/"*.sh

# Create default config if not exists
if [[ ! -f "$CW_DIR/config.json" ]]; then
    echo "  → Création de la config par défaut..."
    cp "$SCRIPT_DIR/src/config.default.json" "$CW_DIR/config.json"
fi

# Configure Claude Code hooks
echo "  → Configuration des hooks Claude Code..."
CLAUDE_SETTINGS="$HOME/.claude/settings.json"
if [[ -f "$CLAUDE_SETTINGS" ]]; then
    # Check if hooks already configured
    if jq -e '.hooks.SubagentStart' "$CLAUDE_SETTINGS" &>/dev/null; then
        echo "  ✓ Hooks déjà configurés"
    else
        # Add hooks to existing settings
        tmp=$(mktemp)
        jq '.hooks = {
            "SubagentStart": [{
                "matcher": "",
                "hooks": [{
                    "type": "command",
                    "command": "bash ~/.cw/hooks/on-subagent-start.sh",
                    "timeout": 5
                }]
            }],
            "SubagentStop": [{
                "matcher": "",
                "hooks": [{
                    "type": "command",
                    "command": "bash ~/.cw/hooks/on-subagent-stop.sh",
                    "timeout": 5
                }]
            }]
        }' "$CLAUDE_SETTINGS" > "$tmp" && mv "$tmp" "$CLAUDE_SETTINGS"
        echo "  ✓ Hooks ajoutés"
    fi
else
    echo "  ⚠ Claude Code settings non trouvé. Configure les hooks manuellement."
fi

# Check PATH
if [[ ":$PATH:" != *":$BIN_DIR:"* ]]; then
    echo ""
    echo "  ⚠ $BIN_DIR n'est pas dans ton PATH"
    echo "  Ajoute cette ligne à ton ~/.zshrc :"
    echo ""
    echo "    export PATH=\"\$HOME/.local/bin:\$PATH\""
    echo ""
fi

echo ""
echo "  ✓ Installation terminée !"
echo ""
echo "  Lance : cw"
echo ""
