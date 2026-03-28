#!/usr/bin/env bash
# prepare-agents.sh — create isolated working directories for research subagents.
# Each agent gets its own copy of the harness + a customised program.md.
# This is called by the main OpenClaw agent before sessions_spawn.
#
# Usage:
#   bash prepare-agents.sh --agents 4 --templates architecture,optimizer,general,general
#   bash prepare-agents.sh --agents 2 --templates general,general --time-budget 300
#   bash prepare-agents.sh --agents 3 --templates architecture,optimizer,general --runtime subagents
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"
BASE_DIR="${LITMUS_BASE:-$HOME/.litmus}"
HARNESS_DIR="$BASE_DIR/harness"
SHARED_DIR="$BASE_DIR/shared"
TEMPLATES_DIR="$REPO_DIR/references/templates"

NUM_AGENTS=2
TEMPLATES_CSV="general,general"
TIME_BUDGET=300
RUNTIME="subagents"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --agents)      NUM_AGENTS="$2";    shift 2 ;;
    --templates)   TEMPLATES_CSV="$2"; shift 2 ;;
    --time-budget) TIME_BUDGET="$2";   shift 2 ;;
    --runtime)     RUNTIME="$2";       shift 2 ;;
    *) echo "Unknown arg: $1"; exit 1 ;;
  esac
done

IFS=',' read -ra TEMPLATES <<< "$TEMPLATES_CSV"

# Detect GPU count
if command -v nvidia-smi &>/dev/null; then
  GPU_COUNT=$(nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null | wc -l | tr -d ' ')
else
  GPU_COUNT=1
fi

echo "=== Preparing $NUM_AGENTS research agent workspace(s) ==="
echo "Templates:   ${TEMPLATES[*]}"
echo "Time budget: ${TIME_BUDGET}s per experiment"
echo "Runtime:     $RUNTIME"
echo "GPUs:        $GPU_COUNT"
echo ""

AGENT_PATHS=()

for i in $(seq 1 "$NUM_AGENTS"); do
  # Derive template for this agent (cycle if fewer templates than agents)
  TEMPLATE_IDX=$(( (i - 1) % ${#TEMPLATES[@]} ))
  TEMPLATE="${TEMPLATES[$TEMPLATE_IDX]}"

  # Derive focus short-name for agentId (e.g. "arch", "opt", "gen")
  case "$TEMPLATE" in
    architecture)   SHORT="arch" ;;
    optimizer)      SHORT="opt"  ;;
    regularization) SHORT="reg"  ;;
    tokenization)   SHORT="tok"  ;;
    general)        SHORT="gen"  ;;
    *)              SHORT="$TEMPLATE" ;;
  esac

  AGENT_ID="${SHORT}-${i}"
  AGENT_DIR="$BASE_DIR/agents/$AGENT_ID"
  GPU_ID=$(( (i - 1) % GPU_COUNT ))

  echo "Agent $i: id=$AGENT_ID  template=$TEMPLATE  gpu=$GPU_ID  dir=$AGENT_DIR"

  # Create fresh workspace
  rm -rf "$AGENT_DIR"
  mkdir -p "$AGENT_DIR"

  # Copy harness files (not .git — agent gets its own git history)
  rsync -a --exclude='.git' --exclude='results.tsv' --exclude='run.log' \
    "$HARNESS_DIR/" "$AGENT_DIR/"

  # Initialise git repo for this agent
  git -C "$AGENT_DIR" init -q
  git -C "$AGENT_DIR" add -A
  git -C "$AGENT_DIR" -c user.email="agent@litmus" -c user.name="Agent $AGENT_ID" \
    commit -q -m "initial: agent-$AGENT_ID baseline"
  git -C "$AGENT_DIR" checkout -q -b "litmus/agent-$AGENT_ID-$(date +%Y%m%d)"

  # Build program.md: inject agent config header + focus template + base program
  FOCUS_CONTENT=""
  if [ -f "$TEMPLATES_DIR/$TEMPLATE.md" ]; then
    FOCUS_CONTENT="$(cat "$TEMPLATES_DIR/$TEMPLATE.md")"
  fi

  # Replace placeholders in program.md and prepend config block
  CONFIG_HEADER="<!-- AGENT_ID: $i -->
<!-- TOTAL_AGENTS: $NUM_AGENTS -->
<!-- RESEARCH_FOCUS: $TEMPLATE -->
<!-- SHARED_DIR: $SHARED_DIR -->
<!-- GPU_ID: $GPU_ID -->
<!-- TIME_BUDGET: $TIME_BUDGET -->
<!-- RUNTIME: $RUNTIME -->"

  PROGRAM_BASE="$(cat "$REPO_DIR/references/program.md")"

  # Substitute placeholder comments with actual values
  PROGRAM_BASE="${PROGRAM_BASE//<!-- AGENT_ID: 1 -->/$CONFIG_HEADER}"
  PROGRAM_BASE="${PROGRAM_BASE//<!-- TOTAL_AGENTS: 4 -->}"
  PROGRAM_BASE="${PROGRAM_BASE//<!-- RESEARCH_FOCUS: general -->}"
  PROGRAM_BASE="${PROGRAM_BASE//<!-- SHARED_DIR: ~/.litmus\/shared -->}"
  PROGRAM_BASE="${PROGRAM_BASE//<!-- GPU_ID: 0 -->}"

  # Replace literal placeholder strings in program body
  PROGRAM_BASE="${PROGRAM_BASE//AGENT_ID/$i}"
  PROGRAM_BASE="${PROGRAM_BASE//GPU_ID/$GPU_ID}"
  PROGRAM_BASE="${PROGRAM_BASE//SHARED_DIR/$SHARED_DIR}"

  # Inject focus template into the Research Focus section
  PROGRAM_FINAL="${PROGRAM_BASE//<!-- FOCUS_INSTRUCTIONS injected here by prepare-agents.sh -->/$FOCUS_CONTENT}"

  echo "$PROGRAM_FINAL" > "$AGENT_DIR/program.md"

  AGENT_PATHS+=("$AGENT_DIR")
  echo "  ✅ Workspace ready: $AGENT_DIR"
done

echo ""
echo "=== Agent workspaces ready ==="
echo ""

if [ "$RUNTIME" = "claude-code" ]; then
  echo "Spawn commands (Claude Code sessions):"
  echo ""
  for i in $(seq 1 "$NUM_AGENTS"); do
    TEMPLATE_IDX=$(( (i - 1) % ${#TEMPLATES[@]} ))
    TEMPLATE="${TEMPLATES[$TEMPLATE_IDX]}"
    case "$TEMPLATE" in
      architecture)   SHORT="arch" ;;
      optimizer)      SHORT="opt"  ;;
      regularization) SHORT="reg"  ;;
      tokenization)   SHORT="tok"  ;;
      general)        SHORT="gen"  ;;
      *)              SHORT="$TEMPLATE" ;;
    esac
    AGENT_ID="${SHORT}-${i}"
    AGENT_DIR="$BASE_DIR/agents/$AGENT_ID"
    echo "  claude --session-id \"litmus-worker-$AGENT_ID\" --cwd \"$AGENT_DIR\" --print \"Read program.md and run the research loop forever.\" &"
  done
  echo ""
  echo "Note: Claude Code agents are not managed by the subagents tool — use process management to monitor."
else
  echo "Spawn commands (OpenClaw native subagents):"
  echo ""
  for i in $(seq 1 "$NUM_AGENTS"); do
    TEMPLATE_IDX=$(( (i - 1) % ${#TEMPLATES[@]} ))
    TEMPLATE="${TEMPLATES[$TEMPLATE_IDX]}"
    case "$TEMPLATE" in
      architecture)   SHORT="arch" ;;
      optimizer)      SHORT="opt"  ;;
      regularization) SHORT="reg"  ;;
      tokenization)   SHORT="tok"  ;;
      general)        SHORT="gen"  ;;
      *)              SHORT="$TEMPLATE" ;;
    esac
    AGENT_ID="${SHORT}-${i}"
    AGENT_DIR="$BASE_DIR/agents/$AGENT_ID"
    echo "  sessions_spawn  task:\"Read program.md and run the research loop forever.\"  runtime:\"subagent\"  mode:\"session\"  agentId:\"litmus-worker-$AGENT_ID\"  cwd:\"$AGENT_DIR\""
  done
  echo ""
  echo "Then: sessions_yield  message:\"Research agents started.\""
fi
