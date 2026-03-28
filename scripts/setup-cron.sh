#!/usr/bin/env bash
# setup-cron.sh — register the Litmus Director cron jobs via the OpenClaw cron tool.
#
# This script outputs the cron tool calls that the OpenClaw agent should run.
# The agent can copy-paste or run them directly.
#
# Usage: bash scripts/setup-cron.sh [--timezone "America/New_York"]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"
BASE_DIR="${LITMUS_BASE:-$HOME/.litmus}"
SHARED_DIR="$BASE_DIR/shared"
REFERENCES_DIR="$REPO_DIR/references"
TZ="${1:-UTC}"

# Parse --timezone flag
while [[ $# -gt 0 ]]; do
  case "$1" in
    --timezone) TZ="$2"; shift 2 ;;
    *) shift ;;
  esac
done

echo "=== Litmus Cron Setup ==="
echo "Timezone: $TZ"
echo "Director tasks: $REFERENCES_DIR"
echo ""
echo "Ask your OpenClaw agent to run these cron tool calls:"
echo "(Or paste the JSON directly into the gateway API)"
echo ""

# Read director task files and escape for JSON
director_task() {
  local file="$REFERENCES_DIR/$1"
  if [ -f "$file" ]; then
    # Read file content, escape for use as a JSON string value
    python3 -c "
import json, sys
content = open('$file').read()
# Inject SHARED_DIR into the content
content = content.replace('SHARED_DIR', '$SHARED_DIR')
print(json.dumps(content))
" 2>/dev/null || echo '"[read '"$file"' for task content]"'
  else
    echo '"['"$file"' not found]"'
  fi
}

cat << EOF
============================================================
CRON JOB 1: Director (every 2 hours, research hours only)
============================================================
cron action:"add" job:{
  "name": "litmus-director",
  "enabled": true,
  "schedule": { "kind": "cron", "expr": "0 */2 6-2 * * *", "tz": "$TZ" },
  "sessionTarget": "main",
  "wakeMode": "now",
  "payload": {
    "kind": "agentTurn",
    "message": "Run the Litmus Director cycle. Read $(cat $REFERENCES_DIR/director.md | head -3 | tail -1). Full instructions in $REFERENCES_DIR/director.md — read that file first."
  },
  "delivery": { "mode": "none" }
}

============================================================
CRON JOB 2: Leisure Mode (midnight — enters thinking mode)
============================================================
cron action:"add" job:{
  "name": "litmus-leisure",
  "enabled": true,
  "schedule": { "kind": "cron", "expr": "0 0 3 * * *", "tz": "$TZ" },
  "sessionTarget": "main",
  "wakeMode": "now",
  "payload": {
    "kind": "agentTurn",
    "message": "Run the Litmus leisure session. Full instructions in $REFERENCES_DIR/leisure.md — read that file first. Steer all workers into leisure mode, then begin the overnight thinking session."
  },
  "delivery": { "mode": "none" }
}

============================================================
CRON JOB 3: Dawn (06:00 — wakes from leisure, queues experiments)
============================================================
cron action:"add" job:{
  "name": "litmus-dawn",
  "enabled": true,
  "schedule": { "kind": "cron", "expr": "0 0 6 * * *", "tz": "$TZ" },
  "sessionTarget": "main",
  "wakeMode": "now",
  "payload": {
    "kind": "agentTurn",
    "message": "Run the Litmus dawn session. Full instructions in $REFERENCES_DIR/dawn.md — read that file first. Wake workers from leisure mode and queue overnight ideas."
  },
  "delivery": { "mode": "none" }
}

============================================================
CRON JOB 4: Watchdog (every 30 minutes)
============================================================
cron action:"add" job:{
  "name": "litmus-watchdog",
  "enabled": true,
  "schedule": { "kind": "every", "everyMs": 1800000 },
  "sessionTarget": "main",
  "wakeMode": "now",
  "payload": {
    "kind": "agentTurn",
    "message": "Run the Litmus watchdog check. Full instructions in $REFERENCES_DIR/watchdog.md — read that file first. Keep it under 3 minutes total."
  },
  "delivery": { "mode": "none" }
}

============================================================
CRON JOB 5: Morning Digest (08:00)
============================================================
cron action:"add" job:{
  "name": "litmus-digest",
  "enabled": true,
  "schedule": { "kind": "cron", "expr": "0 0 8 * * *", "tz": "$TZ" },
  "sessionTarget": "main",
  "wakeMode": "now",
  "payload": {
    "kind": "agentTurn",
    "message": "Write and deliver the Litmus morning research digest. Full instructions in $REFERENCES_DIR/digest.md — read that file first. Write for a researcher, not a sysadmin."
  },
  "delivery": {
    "mode": "announce",
    "channel": "last",
    "bestEffort": true
  }
}
EOF

echo ""
echo "=== Shared file structure expected at: $SHARED_DIR ==="
ls "$SHARED_DIR" 2>/dev/null || echo "(run setup.sh first to create these)"
