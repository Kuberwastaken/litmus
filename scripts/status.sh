#!/usr/bin/env bash
# status.sh — show experiment counts and best val_bpb per agent workspace.
# The actual agent liveness is tracked by OpenClaw (use `subagents action:list`).
# This script reports on the ML experiment data stored in each workspace.
set -euo pipefail

BASE_DIR="${LITMUS_BASE:-$HOME/.litmus}"
SHARED_DIR="$BASE_DIR/shared"

if [ ! -d "$BASE_DIR/agents" ]; then
  echo "No agent workspaces found. Run setup.sh and prepare-agents.sh first."
  exit 1
fi

AGENT_DIRS=("$BASE_DIR"/agents/*)
if [ ${#AGENT_DIRS[@]} -eq 0 ] || [ ! -d "${AGENT_DIRS[0]}" ]; then
  echo "No agent workspaces found in $BASE_DIR/agents/"
  exit 0
fi

echo "=== Litmus Agent Status ==="
echo "Base: $BASE_DIR"
echo "Time: $(date)"
echo ""
printf "%-20s  %-6s  %-12s  %-10s  %-s\n" "AGENT" "EXPS" "BEST val_bpb" "KEEPS" "LAST EXPERIMENT"
printf "%-20s  %-6s  %-12s  %-10s  %-s\n" "--------------------" "------" "------------" "----------" "---------------"

for AGENT_DIR in "$BASE_DIR"/agents/*/; do
  AGENT_ID=$(basename "$AGENT_DIR")
  TSV="$AGENT_DIR/results.tsv"

  if [ ! -f "$TSV" ]; then
    printf "%-20s  %-6s  %-12s  %-10s  %-s\n" "$AGENT_ID" "0" "-" "-" "(no data yet)"
    continue
  fi

  # Skip header line
  DATA=$(tail -n +2 "$TSV")
  if [ -z "$DATA" ]; then
    printf "%-20s  %-6s  %-12s  %-10s  %-s\n" "$AGENT_ID" "0" "-" "-" "(no experiments yet)"
    continue
  fi

  TOTAL=$(echo "$DATA" | wc -l | tr -d ' ')
  KEEPS=$(echo "$DATA" | awk -F'\t' '$4 == "keep"' | wc -l | tr -d ' ')

  # Best val_bpb (exclude crashes with val_bpb=0.000000)
  BEST=$(echo "$DATA" | awk -F'\t' '$4 != "crash" && $2 > 0 {print $2}' | sort -n | head -1)
  [ -z "$BEST" ] && BEST="-"

  # Last experiment description
  LAST=$(echo "$DATA" | tail -1 | awk -F'\t' '{print $5}' | cut -c1-40)
  [ -z "$LAST" ] && LAST="-"

  printf "%-20s  %-6s  %-12s  %-10s  %-s\n" "$AGENT_ID" "$TOTAL" "$BEST" "$KEEPS" "$LAST"
done

echo ""

# Global best
echo "--- Global best across all agents ---"
GLOBAL_BEST=""
GLOBAL_AGENT=""
for AGENT_DIR in "$BASE_DIR"/agents/*/; do
  TSV="$AGENT_DIR/results.tsv"
  [ ! -f "$TSV" ] && continue
  BEST=$(tail -n +2 "$TSV" | awk -F'\t' '$4 != "crash" && $2 > 0 {print $2}' | sort -n | head -1)
  [ -z "$BEST" ] && continue
  if [ -z "$GLOBAL_BEST" ] || awk "BEGIN {exit !($BEST < $GLOBAL_BEST)}"; then
    GLOBAL_BEST="$BEST"
    GLOBAL_AGENT=$(basename "$AGENT_DIR")
  fi
done

if [ -n "$GLOBAL_BEST" ]; then
  echo "  val_bpb: $GLOBAL_BEST  (agent: $GLOBAL_AGENT)"
else
  echo "  No completed experiments yet."
fi

echo ""
echo "Tip: 'subagents action:list' in OpenClaw shows which agents are currently running."
echo "Tip: 'bash results.sh --top 10' for the full leaderboard."
