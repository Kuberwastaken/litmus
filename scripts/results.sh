#!/usr/bin/env bash
# results.sh — cross-agent experiment leaderboard.
# Shows top N experiments by val_bpb across all agent workspaces.
set -euo pipefail

BASE_DIR="${LITMUS_BASE:-$HOME/.litmus}"
TOP_N=10

while [[ $# -gt 0 ]]; do
  case "$1" in
    --top) TOP_N="$2"; shift 2 ;;
    *) echo "Unknown arg: $1"; exit 1 ;;
  esac
done

if [ ! -d "$BASE_DIR/agents" ]; then
  echo "No agent workspaces. Run setup.sh first."
  exit 1
fi

# Aggregate all results across agents into a temp file
TMPFILE=$(mktemp)
trap 'rm -f "$TMPFILE"' EXIT

for AGENT_DIR in "$BASE_DIR"/agents/*/; do
  AGENT_ID=$(basename "$AGENT_DIR")
  TSV="$AGENT_DIR/results.tsv"
  [ ! -f "$TSV" ] && continue
  # Add agent ID as first column
  tail -n +2 "$TSV" | awk -v agent="$AGENT_ID" -F'\t' \
    '$4 != "crash" && $2 > 0 {print agent "\t" $0}' >> "$TMPFILE"
done

if [ ! -s "$TMPFILE" ]; then
  echo "No completed experiments yet across any agent."
  exit 0
fi

echo "=== Litmus Leaderboard (top $TOP_N) ==="
echo "Time: $(date)"
echo ""
printf "%-4s  %-20s  %-8s  %-12s  %-8s  %-s\n" "RANK" "AGENT" "COMMIT" "val_bpb" "MEM(GB)" "DESCRIPTION"
printf "%-4s  %-20s  %-8s  %-12s  %-8s  %-s\n" "----" "--------------------" "--------" "------------ " "--------" "-----------"

sort -t$'\t' -k3 -n "$TMPFILE" | head -n "$TOP_N" | \
awk -F'\t' '{
  rank++
  printf "%-4s  %-20s  %-8s  %-12s  %-8s  %-s\n", rank, $1, $2, $3, $4, $6
}'

echo ""

# Total counts
TOTAL=$(wc -l < "$TMPFILE" | tr -d ' ')
AGENT_COUNT=$(ls -d "$BASE_DIR"/agents/*/ 2>/dev/null | wc -l | tr -d ' ')
echo "Total experiments: $TOTAL across $AGENT_COUNT agent(s)"

# Discoveries
DISC="$BASE_DIR/shared/discoveries.md"
if [ -f "$DISC" ]; then
  DISC_COUNT=$(grep -c "^## Agent" "$DISC" 2>/dev/null || echo 0)
  echo "Shared discoveries: $DISC_COUNT entries in shared/discoveries.md"
fi
