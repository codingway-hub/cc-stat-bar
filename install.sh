
#!/bin/bash
set -e

CLAUDE_DIR="$HOME/.claude"
SCRIPT_PATH="$CLAUDE_DIR/statusline.sh"
SETTINGS_PATH="$CLAUDE_DIR/settings.json"

# Check dependencies
if ! command -v jq &>/dev/null; then
  echo "Error: jq is required. Install with: brew install jq"
  exit 1
fi

mkdir -p "$CLAUDE_DIR"

# Write statusline.sh
cat > "$SCRIPT_PATH" << 'EOF'
#!/bin/bash
input=$(cat)

MODEL=$(echo "$input" | jq -r '.model.display_name // "Unknown"')
PCT=$(echo "$input" | jq -r '.context_window.used_percentage // 0' | awk '{printf "%d", $1}')

BAR_WIDTH=10
FILLED=$((PCT * BAR_WIDTH / 100))
EMPTY=$((BAR_WIDTH - FILLED))
BAR=""
for ((i=0; i<FILLED; i++)); do BAR="${BAR}█"; done
for ((i=0; i<EMPTY; i++)); do BAR="${BAR} "; done

fmt_k() {
  awk -v n="$1" 'BEGIN {
    if (n >= 1000) printf "%.0fk", n/1000
    else printf "%d", n
  }'
}

IN_TOK=$(echo "$input" | jq -r '.context_window.total_input_tokens // 0')
OUT_TOK=$(echo "$input" | jq -r '.context_window.total_output_tokens // 0')
TOTAL_TOK=$((IN_TOK + OUT_TOK))
COST=$(echo "$input" | jq -r '.cost.total_cost_usd // 0' | awk '{printf "%.2f", $1}')

echo "${MODEL} | [${BAR}] ${PCT}% | \$${COST} | $(fmt_k $TOTAL_TOK) token(i: $(fmt_k $IN_TOK); o: $(fmt_k $OUT_TOK))"
EOF

chmod +x "$SCRIPT_PATH"
echo "✓ statusline.sh installed"

# Merge statusLine config into settings.json (preserve existing config)
if [ ! -f "$SETTINGS_PATH" ]; then
  echo '{}' > "$SETTINGS_PATH"
fi

UPDATED=$(jq '. + {"statusLine": {"type": "command", "command": "~/.claude/statusline.sh"}}' "$SETTINGS_PATH")
echo "$UPDATED" > "$SETTINGS_PATH"
echo "✓ settings.json updated"

echo ""
echo "Done! Restart Claude Code to see the status bar."
