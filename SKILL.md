---
name: litmus
version: 0.1.0
description: "Parallel autonomous ML research agents with a built-in Director, circadian rhythm (leisure 03:00–06:00 for paper reading and creative thinking; research mode the rest of the day), anomaly detection lab, and morning digest. Uses OpenClaw sessions_spawn, cron, and steer natively — no external CLI processes. Use when: (1) start or run ML research agents overnight, (2) check agent status or experiment results, (3) view leaderboard or morning digest, (4) steer or stop agents, (5) ask what agents discovered or are exploring, (6) set up Litmus for the first time. NOT for: general coding, non-ML tasks, or machines without a GPU."
homepage: https://github.com/kuberwastaken/litmus
source: https://github.com/kuberwastaken/litmus
license: MIT-0
tags: [research, ml, machine-learning, training, autonomous-agents, overnight, experiments, gpu, llm, autoresearch]
metadata:
  openclaw:
    emoji: "🔬"
    requires:
      bins: ["uv", "git"]
    recommends:
      bins: ["nvidia-smi"]
    os: [linux, darwin]
    configPaths: ["~/.litmus/"]
---

# Litmus — Parallel Autonomous ML Research Agents

Litmus spawns multiple OpenClaw subagents that experiment on your GPU overnight. Each modifies
`train.py`, runs a fixed 5-minute training budget, checks `val_bpb`, keeps improvements, reverts
failures — and loops forever.

**What makes it more than autoresearch**: a Director runs on cron every 2 hours to steer workers,
detect anomalies, and scan papers. At 03:00, workers enter **leisure mode** — 3 hours of reading
papers, noticing contradictions, writing speculative hypotheses. At 06:00, the best ideas are
queued as experiments. At 08:00, a research narrative lands in your chat.

Everything is a native OpenClaw subagent. No external processes, no PID files.

---

## First-Time Setup

**Recommended** — ask your OpenClaw agent (runs a guided onboarding conversation):
> "Install https://clawhub.ai/kuberwastaken/litmus and set it up for my machine"

Full onboarding instructions: `{baseDir}/references/onboarding.md` — read that file first.

**Or manually:**
```bash
git clone https://github.com/kuberwastaken/litmus ~/.litmus
bash ~/.litmus/scripts/setup.sh
```

Clones Karpathy's training harness, installs Python deps via `uv`, downloads ~1 GB of training
data. Wait for it to finish.

---

## Starting Research

### 1 — Prepare workspaces

```bash
bash {baseDir}/scripts/prepare-agents.sh --agents 4 --templates architecture,optimizer,general,general
```

Creates isolated working directories under `~/.litmus/agents/`, each with an injected `program.md`.

### 2 — Spawn research subagents

```
sessions_spawn
  task: "You are autonomous ML research agent 1 of 4. Read program.md and begin the research
         loop immediately. Loop forever."
  runtime: "subagent"
  mode: "session"
  agentId: "litmus-worker-arch-1"
  cwd: "~/.litmus/agents/arch-1"
```

Repeat for each agent, then:
```
sessions_yield message: "Research agents running. I'll notify you on new discoveries."
```

**Templates**: `architecture` · `optimizer` · `regularization` · `general`
Full template details: `{baseDir}/references/templates/`

### 3 — Start the Director Layer

```bash
bash {baseDir}/scripts/setup-cron.sh --timezone "Your/Timezone"
```

Registers 5 cron jobs (see below). Review the output and run each `cron add` call.

| Cron | Schedule | Role |
|---|---|---|
| `litmus-director` | Every 2h, 06:00–03:00 | Reviews results, steers workers, anomaly detection |
| `litmus-leisure` | 03:00 daily | Switches workers to paper-reading / thinking mode |
| `litmus-dawn` | 06:00 daily | Wakes workers, queues overnight ideas as experiments |
| `litmus-watchdog` | Every 30 min | Stagnation detection, hung worker alerts |
| `litmus-digest` | 08:00 daily | Morning research narrative delivered to your chat |

---

## Managing Agents

**Status** (experiment counts, best val_bpb per worker):
```bash
bash {baseDir}/scripts/status.sh
```

**Leaderboard** (cross-agent top results):
```bash
bash {baseDir}/scripts/results.sh --top 10
```

**Steer** (redirect mid-run, no restart):
```
subagents action: "steer"  target: "litmus-worker-arch-1"
  message: "Stop refining depth. Focus on WINDOW_PATTERN — SLSL and LSLS haven't been tried."
```

**Stop**:
```
subagents action: "kill"  target: "all"
```

**Stop Director cron jobs**:
```
cron action: "update"  jobId: "litmus-director"  patch: { "enabled": false }
```
(repeat for `litmus-leisure`, `litmus-dawn`, `litmus-watchdog`, `litmus-digest`)

---

## What Agents Write Overnight

| File | Contents |
|---|---|
| `~/.litmus/shared/discoveries.md` | Confirmed improvements with mechanistic explanation |
| `~/.litmus/shared/anomalies.md` | Unexpected results flagged for investigation |
| `~/.litmus/shared/moonshot-ideas.md` | Speculative hypotheses from leisure sessions |
| `~/.litmus/shared/morning-queue.md` | Today's assigned experiments from overnight thinking |
| `~/.litmus/shared/midnight-reflections.md` | Leisure agent's nightly research narrative |

Read any of these with `bash command: "cat ~/.litmus/shared/<file>"`.

---

## Reference Files

These are loaded by cron agents and workers — you can read them for full details:

- `{baseDir}/references/onboarding.md` — first-time setup conversation instructions
- `{baseDir}/references/program.md` — worker agent loop instructions
- `{baseDir}/references/director.md` — Director cron task
- `{baseDir}/references/leisure.md` — Leisure mode cron task
- `{baseDir}/references/dawn.md` — Dawn cron task
- `{baseDir}/references/watchdog.md` — Watchdog cron task
- `{baseDir}/references/digest.md` — Morning digest cron task
- `{baseDir}/references/templates/` — Research focus templates
