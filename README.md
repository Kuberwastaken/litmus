# Litmus — Parallel Autonomous ML Research Agents

> *Autoresearch gives you a worker. Litmus gives you a research organisation.*

Litmus is an [OpenClaw](https://github.com/openclaw/openclaw) skill that turns your always-on GPU machine into a self-directing ML research lab. Multiple native subagents run experiments overnight, a Director steers them every two hours, a circadian rhythm shifts agents into creative thinking at 3am, and a research narrative lands in your chat by 8am.

Built on [Karpathy's autoresearch](https://github.com/karpathy/autoresearch) training harness. Designed for OpenClaw — everything is a native `sessions_spawn` subagent. No external CLI processes, no PID files, no polling.

---

## What Litmus does that autoresearch doesn't

| Feature | autoresearch | Litmus |
|---|---|---|
| Parallel agents | Single agent | 2–8 workers, each on a separate GPU or isolated workspace |
| Coordination | None | Cross-agent shared knowledge (`discoveries.md`, `anomalies.md`) |
| Direction | None | Director cron: steers workers, detects stagnation, cross-pollinates ideas |
| Circadian rhythm | None | Leisure 03:00–06:00: paper reading, contradiction analysis, moonshot ideas |
| Morning briefing | None | Research narrative delivered to your Telegram at 08:00 |
| Anomaly lab | Manual | Workers flag surprises; Director assigns investigation |
| Setup | Manual | Conversational: agent checks your GPU, proposes config, sets up cron |

---

## Install

The simplest way to install Litmus is to ask your OpenClaw agent directly:

> **"Install https://clawhub.ai/kuberwastaken/litmus and set it up for my machine"**

Your agent will:
1. Install the skill from ClawHub
2. Check your GPU (`nvidia-smi`), count available devices, assess VRAM
3. Recommend how many research agents to run
4. Ask your timezone and preferred leisure window (default: 03:00–06:00)
5. Run `setup.sh` to download training data (~1 GB, ~5 minutes)
6. Prepare agent workspaces and register cron jobs
7. Spawn research agents and yield

**Or, step by step:**

```bash
# Via ClawHub CLI
npx clawhub install litmus

# Or manually
git clone https://github.com/kuberwastaken/litmus ~/.openclaw/skills/litmus
bash ~/.openclaw/skills/litmus/scripts/setup.sh
```

**Requirements:** Linux or macOS, NVIDIA GPU with CUDA, `uv`, `git`. See [INSTALL.md](INSTALL.md).

---

## Architecture

```
You (Telegram)
    │  "set up Litmus on this machine"
    ▼
OpenClaw main agent  ←────────────────────────────────────────────────────────┐
    │  checks GPU, asks timezone, proposes config                              │
    │  runs: bash scripts/setup.sh                                             │
    │  runs: bash scripts/prepare-agents.sh --agents 4                        │
    │                                                                          │
    ├─ sessions_spawn  agentId:"litmus-worker-arch-1"  cwd:"~/.litmus/agents/arch-1"
    ├─ sessions_spawn  agentId:"litmus-worker-arch-2"  cwd:"~/.litmus/agents/arch-2"
    ├─ sessions_spawn  agentId:"litmus-worker-opt-3"   cwd:"~/.litmus/agents/opt-3"
    ├─ sessions_spawn  agentId:"litmus-worker-gen-4"   cwd:"~/.litmus/agents/gen-4"
    │
    └─ sessions_yield  ← main agent yields; workers run independently


Each research worker (persistent OpenClaw session, loops forever):
    reads program.md → loop:
        1. check ~/.litmus/shared/mode.txt
           → "leisure": enter thinking mode (see below)
           → "research": continue experiment loop
        2. read discoveries.md, paper-ideas.md, morning-queue.md
        3. write hypothesis to experiment_log.md
        4. edit train.py → git commit
        5. CUDA_VISIBLE_DEVICES=N uv run train.py  (5-minute budget)
        6. val_bpb improved? → keep commit, update discoveries.md if global best
                             → else git reset HEAD~1 --hard
        7. log to results.tsv; flag anomalies to anomalies.md
        8. if new global best: openclaw system event --text "🔬 ..." --mode now


Director (cron, every 2h during 06:00–03:00):
    reads all results.tsv → computes per-worker improvement rate
    detects stagnation (< 0.0001 bpb/experiment over 15 runs) → steers or cross-pollinates
    reviews anomalies.md → assigns surprising results for investigation
    notifies you only on significant events


Circadian rhythm:
    03:00 ─── litmus-leisure cron fires
              writes "leisure" to mode.txt
              reads arxiv (3 curl searches) → extracts concrete ideas
              finds contradictions across results.tsv files
              writes moonshot-ideas.md, midnight-reflections.md, leisure-handoff.md

    06:00 ─── litmus-dawn cron fires
              writes "research" to mode.txt → workers wake up
              triages moonshots: GREEN (immediate), YELLOW (queue), RED (flag user)
              writes morning-queue.md with per-worker assignments

    08:00 ─── litmus-digest cron fires → delivered to your Telegram
              research narrative: headline result, top 3 experiments, what failed,
              most surprising thing, overnight thinking summary, today's agenda
```

---

## Conversational Setup

When you ask your OpenClaw agent to set up Litmus, it runs a short onboarding conversation before spawning anything:

```
You: "Install https://clawhub.ai/kuberwastaken/litmus and set it up for my machine"

Agent: Checking your system...
       ✅ GPU detected: NVIDIA RTX 4090 (24 GB VRAM) × 1
       ✅ uv installed, git installed

       With one 24 GB GPU I'd suggest 2–3 research agents.
       Each gets 5 minutes per experiment, so they'll interleave nicely.

       A few quick questions:
       1. What's your timezone? (e.g. America/New_York, Europe/London, Asia/Tokyo)
       2. Leisure window — I default to 03:00–06:00 local time for paper reading
          and creative thinking. Want to adjust that?
       3. How many agents? I suggest 3: one architecture-focused, one optimizer-focused,
          one generalist.

       Happy to start now, or wait until tonight?

You: "Timezone is Europe/London, rest is fine, start now"

Agent: Perfect. Running setup...
       [setup.sh output]
       [prepare-agents.sh creates 3 workspaces]
       Spawning workers... ✅ litmus-worker-arch-1 ✅ litmus-worker-opt-2 ✅ litmus-worker-gen-3
       Registering cron jobs (Director, Leisure, Dawn, Watchdog, Digest)... ✅

       Research is running. I'll message you at 08:00 with a digest.
       Check in any time: "How are the agents doing?"
```

The onboarding instructions live in [`references/onboarding.md`](references/onboarding.md).

---

## Cron Layer

| Job | Schedule | Role |
|---|---|---|
| `litmus-director` | Every 2h, 06:00–03:00 | Reviews results, steers workers, anomaly detection, stagnation response |
| `litmus-leisure` | 03:00 daily | Switches workers to thinking mode, reads arxiv, writes moonshots |
| `litmus-dawn` | 06:00 daily | Wakes workers, triages overnight ideas, writes morning-queue |
| `litmus-watchdog` | Every 30 min | Hung worker detection, liveness check, plateau alerts |
| `litmus-digest` | 08:00 daily | Morning research narrative → delivered to your chat |

Register all five with:

```bash
bash {baseDir}/scripts/setup-cron.sh --timezone "Your/Timezone"
```

---

## Managing Agents

**Check status** (experiment counts, best val_bpb, last experiment per worker):
```bash
bash {baseDir}/scripts/status.sh
```

**Leaderboard** (cross-agent top results):
```bash
bash {baseDir}/scripts/results.sh --top 10
```

**Steer a worker mid-run** (no restart needed):
```
subagents action:"steer" target:"litmus-worker-arch-1"
  message:"Stop refining DEPTH. Focus on WINDOW_PATTERN — SLSL and LSLS haven't been tried."
```

**Stop everything**:
```
subagents action:"kill" target:"all"
```

**Pause the Director** (keep workers running, no more steering or digests):
```
cron action:"update" jobId:"litmus-director" patch:{"enabled": false}
```
Repeat for `litmus-leisure`, `litmus-dawn`, `litmus-watchdog`, `litmus-digest`.

Or just ask your agent: `"Pause the Litmus Director"` / `"Stop all Litmus jobs"`.

---

## Circadian Rhythm

Most ML training runs 24/7 and discovers nothing interesting at 3am. Litmus does something different.

At **03:00**, the leisure cron fires. It writes `"leisure"` to `~/.litmus/shared/mode.txt`. Every worker checks this file at the start of each iteration — when they see "leisure", they stop running experiments and enter a thinking session:

- Read 3–5 arxiv papers (architecture, optimizer, small-model efficiency)
- Look for contradictions between their own results and received wisdom
- Find gaps in `train.py` that nobody has touched
- Write speculative hypotheses labelled by risk (low / medium / high / wild)
- Write a midnight reflection: *what would I try if I had a week?*

At **06:00**, the dawn cron fires. It writes `"research"` back to `mode.txt` and reads the overnight output. It triages moonshot ideas and writes `morning-queue.md` — concrete experiment assignments for each worker, drawn from the night's thinking.

Workers wake up, read their queue, and start running the best ideas immediately.

---

## What Agents Write Overnight

All shared files live at `~/.litmus/shared/`:

| File | Written by | Contains |
|---|---|---|
| `discoveries.md` | Workers | Confirmed improvements with mechanistic explanation |
| `anomalies.md` | Workers + Director | Unexpected results flagged for investigation |
| `moonshot-ideas.md` | Leisure cron | Speculative hypotheses from overnight thinking |
| `morning-queue.md` | Dawn cron | Today's per-worker experiment assignments |
| `midnight-reflections.md` | Leisure cron | Freeform research narrative from overnight session |
| `leisure-handoff.md` | Leisure cron | Structured summary for Dawn to act on |
| `paper-ideas.md` | Leisure cron | Concrete ideas extracted from arxiv papers |
| `watchdog-log.md` | Watchdog | One-line pulse every 30 minutes |

Read any file: `bash command:"cat ~/.litmus/shared/discoveries.md"`

---

## Research Templates

Templates inject a research focus into each worker's `program.md`. Choose per-agent when running `prepare-agents.sh`.

| Template | What it explores |
|---|---|
| `architecture` | Depth, aspect ratio, head dim, window patterns (SLSL/LSLS/etc), KV sharing, value embeddings, softcap, RoPE |
| `optimizer` | Per-matrix learning rates, embedding/unembedding LR, Muon vs AdamW, schedule shape, optimizer internals |
| `regularization` | Softcap, gradient clipping, weight decay, residual scaling, norm structure |
| `general` | Open-ended generalist — tries anything, prefers combinatorial experiments |

Full template files: `{baseDir}/references/templates/`

---

## Repository Layout

```
litmus/
├── SKILL.md                    # ClawHub skill file (published to clawhub.ai/oswalpalash/litmus)
├── INSTALL.md                  # Requirements and install options
├── package.json                # OpenClaw skill package metadata
├── configs/
│   └── default.json            # Default configuration
├── scripts/
│   ├── setup.sh                # One-time setup (clone harness, install deps, prep data)
│   ├── prepare-agents.sh       # Create agent workspaces, inject program.md
│   ├── setup-cron.sh           # Print cron job definitions to register
│   ├── status.sh               # Per-worker experiment stats
│   └── results.sh              # Cross-agent leaderboard
└── references/
    ├── program.md              # Research worker loop instructions (injected into each agent)
    ├── director.md             # Director cron task instructions
    ├── leisure.md              # Leisure mode cron task instructions
    ├── dawn.md                 # Dawn cron task instructions
    ├── watchdog.md             # Watchdog cron task instructions
    ├── digest.md               # Morning digest cron task instructions
    ├── onboarding.md           # Conversational setup agent instructions
    └── templates/
        ├── architecture.md     # Architecture research focus
        ├── optimizer.md        # Optimizer research focus
        ├── regularization.md   # Regularization research focus
        └── general.md          # Open-ended generalist focus
```

The `references/` files are loaded by cron agents and workers as needed — they're not bundled into SKILL.md to keep the skill description lean.

---

## Why OpenClaw Native?

Litmus uses `sessions_spawn` + `subagents` instead of shelling out to `claude --print` or running background processes because:

- **Subagents share auth and tools** — no API key management
- **`subagents action:"steer"`** sends a message mid-run without restarting the agent
- **`subagents action:"list"`** gives liveness without polling or PID files
- **Cron is a first-class primitive** — Director, Leisure, Dawn fire reliably without a scheduler process
- **`delivery.mode:"announce"`** delivers the 08:00 digest to your Telegram natively

---

## License

MIT-0 — do whatever you want with it.
