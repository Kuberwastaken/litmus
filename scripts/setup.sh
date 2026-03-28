#!/usr/bin/env bash
# setup.sh — one-time setup for litmus
# Clones the autoresearch harness, installs deps, prepares training data.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"
BASE_DIR="${LITMUS_BASE:-$HOME/.litmus}"
HARNESS_DIR="$BASE_DIR/harness"
SHARED_DIR="$BASE_DIR/shared"

echo "=== litmus setup ==="
echo "Base directory: $BASE_DIR"

# --- Create directory structure ---
mkdir -p "$BASE_DIR/agents" "$SHARED_DIR" "$BASE_DIR/logs"

# --- Clone autoresearch harness ---
if [ ! -d "$HARNESS_DIR/.git" ]; then
  echo "Cloning autoresearch harness..."
  git clone https://github.com/karpathy/autoresearch "$HARNESS_DIR"
else
  echo "Harness already cloned at $HARNESS_DIR — pulling latest..."
  git -C "$HARNESS_DIR" pull --ff-only || echo "(pull failed — continuing with existing)"
fi

# --- Install Python deps ---
echo "Installing Python dependencies..."
(cd "$HARNESS_DIR" && uv sync)

# --- Check GPU ---
if command -v nvidia-smi &>/dev/null; then
  GPU_COUNT=$(nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null | wc -l | tr -d ' ')
  echo "GPUs detected: $GPU_COUNT"
  nvidia-smi --query-gpu=index,name,memory.total --format=csv,noheader 2>/dev/null \
    | awk -F', ' '{printf "  GPU %s: %s (%s)\n", $1, $2, $3}'
else
  echo "⚠️  nvidia-smi not found — GPU detection skipped. Ensure CUDA is available."
  GPU_COUNT=1
fi

# --- Prepare training data ---
echo "Preparing training data (downloads ~1 GB on first run)..."
echo "  This may take several minutes..."
(cd "$HARNESS_DIR" && uv run prepare.py --num-shards 10)

# --- Initialise shared knowledge files ---
echo "research" > "$SHARED_DIR/mode.txt"
echo "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$SHARED_DIR/mode.txt"
echo "Created $SHARED_DIR/mode.txt (research mode)"

if [ ! -f "$SHARED_DIR/discoveries.md" ]; then
  cat > "$SHARED_DIR/discoveries.md" << 'EOF'
# Shared Discoveries

Cross-agent knowledge base. Each agent appends here when it achieves a new global best val_bpb.
Read this before every experiment to avoid duplicate work and to build on wins.

## Baseline
val_bpb: (run baseline to establish — see results.tsv in each agent workspace)

EOF
  echo "Created $SHARED_DIR/discoveries.md"
fi

for f in anomalies.md moonshot-ideas.md paper-ideas.md midnight-reflections.md watchdog-log.md morning-queue.md leisure-handoff.md; do
  if [ ! -f "$SHARED_DIR/$f" ]; then
    echo "# $f" > "$SHARED_DIR/$f"
    echo "Created $SHARED_DIR/$f"
  fi
done

echo "0" > "$SHARED_DIR/watchdog-full-check.txt"

# --- Done ---
echo ""
echo "✅ Setup complete!"
echo ""
echo "Next steps:"
echo "  1. Ask your OpenClaw agent to start autoresearch agents (see SKILL.md)"
echo "  2. Or manually: bash $SCRIPT_DIR/prepare-agents.sh --agents 2 --templates general,general"
echo ""
echo "GPU count for agent planning: $GPU_COUNT"
