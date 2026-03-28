#!/usr/bin/env bash
# setup-cron.sh — register the Litmus cron jobs via the OpenClaw cron tool.
#
# This script outputs the cron tool calls that the OpenClaw agent should run.
# Run as: bash scripts/setup-cron.sh --timezone "America/New_York"
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"
BASE_DIR="${LITMUS_BASE:-$HOME/.litmus}"
SHARED_DIR="$BASE_DIR/shared"
REFERENCES_DIR="$REPO_DIR/references"
TZ="UTC"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --timezone) TZ="$2"; shift 2 ;;
    *) shift ;;
  esac
done

echo "=== Litmus Cron Setup ==="
echo "Timezone: $TZ"
echo "Reference files: $REFERENCES_DIR"
echo ""
echo "Ask your OpenClaw agent to run these 6 cron tool calls:"
echo ""

cat << EOF
============================================================
CRON 1: Director (every 2 hours, 06:00–03:00 research hours)
============================================================
cron action:"add" job:{
  "name": "litmus-director",
  "enabled": true,
  "schedule": { "kind": "cron", "expr": "0 */2 6-2 * * *", "tz": "$TZ" },
  "sessionTarget": "main",
  "wakeMode": "now",
  "payload": {
    "kind": "agentTurn",
    "message": "Run the Litmus Director cycle. Full instructions in $REFERENCES_DIR/director.md — read that file first. Read attempts from $SHARED_DIR/attempts/ for all metrics."
  },
  "delivery": { "mode": "none" }
}

============================================================
CRON 2: Leisure Mode (03:00 — enters creative thinking mode)
============================================================
cron action:"add" job:{
  "name": "litmus-leisure",
  "enabled": true,
  "schedule": { "kind": "cron", "expr": "0 0 3 * * *", "tz": "$TZ" },
  "sessionTarget": "main",
  "wakeMode": "now",
  "payload": {
    "kind": "agentTurn",
    "message": "Run the Litmus leisure session. Full instructions in $REFERENCES_DIR/leisure.md — read that file first. Write structured YAML-frontmatter notes to $SHARED_DIR/notes/. The Synthesizer reads these at 04:00."
  },
  "delivery": { "mode": "none" }
}

============================================================
CRON 3: Synthesizer (04:00 — distills knowledge into skills library)
============================================================
cron action:"add" job:{
  "name": "litmus-synthesizer",
  "enabled": true,
  "schedule": { "kind": "cron", "expr": "0 0 4 * * *", "tz": "$TZ" },
  "sessionTarget": "main",
  "wakeMode": "now",
  "payload": {
    "kind": "agentTurn",
    "message": "Run the Litmus Synthesizer. Full instructions in $REFERENCES_DIR/synthesizer.md — read that file first. Read all attempts from $SHARED_DIR/attempts/, all notes from $SHARED_DIR/notes/, extract validated skills to $SHARED_DIR/skills/, write research synthesis."
  },
  "delivery": { "mode": "none" }
}

============================================================
CRON 4: Dawn (06:00 — wakes workers, queues experiments)
============================================================
cron action:"add" job:{
  "name": "litmus-dawn",
  "enabled": true,
  "schedule": { "kind": "cron", "expr": "0 0 6 * * *", "tz": "$TZ" },
  "sessionTarget": "main",
  "wakeMode": "now",
  "payload": {
    "kind": "agentTurn",
    "message": "Run the Litmus dawn session. Full instructions in $REFERENCES_DIR/dawn.md — read that file first. Wake workers from leisure mode and queue overnight ideas from the synthesizer output."
  },
  "delivery": { "mode": "none" }
}

============================================================
CRON 5: Watchdog (every 30 minutes)
============================================================
cron action:"add" job:{
  "name": "litmus-watchdog",
  "enabled": true,
  "schedule": { "kind": "every", "everyMs": 1800000 },
  "sessionTarget": "main",
  "wakeMode": "now",
  "payload": {
    "kind": "agentTurn",
    "message": "Run the Litmus watchdog check. Full instructions in $REFERENCES_DIR/watchdog.md — read that file first. Read from $SHARED_DIR/attempts/ for metrics. Keep it under 3 minutes total."
  },
  "delivery": { "mode": "none" }
}

============================================================
CRON 6: Morning Digest (08:00 — delivered to user)
============================================================
cron action:"add" job:{
  "name": "litmus-digest",
  "enabled": true,
  "schedule": { "kind": "cron", "expr": "0 0 8 * * *", "tz": "$TZ" },
  "sessionTarget": "main",
  "wakeMode": "now",
  "payload": {
    "kind": "agentTurn",
    "message": "Write and deliver the Litmus morning research digest. Full instructions in $REFERENCES_DIR/digest.md — read that file first. Include the git tree snapshot from $BASE_DIR/repo. Write for a researcher, not a sysadmin."
  },
  "delivery": {
    "mode": "announce",
    "channel": "last",
    "bestEffort": true
  }
}
EOF

echo ""
echo "=== Cron Schedule Overview ==="
echo "03:00 — Leisure: workers enter creative mode, paper reading, moonshots"
echo "04:00 — Synthesizer: distills notes into skills library, writes research agenda"
echo "06:00 — Dawn: wake workers, queue synthesizer's priority experiments"
echo "08:00 — Digest: morning research narrative delivered to you"
echo "Every 2h — Director: steer workers, Compass Reset on stagnation, cross-pollination"
echo "Every 30m — Watchdog: liveness check, escape mode on zero improvements"
echo ""
echo "Shared state at: $SHARED_DIR"
ls "$SHARED_DIR" 2>/dev/null || echo "(run setup.sh first to create these)"
