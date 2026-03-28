---
name: litmus
description: "Spawn parallel autonomous ML research subagents that experiment overnight directly within OpenClaw. Each subagent independently modifies a training script, runs 5-minute GPU experiments, evaluates val_bpb, and loops — all natively managed by OpenClaw's session system. Use when: (1) user wants to start ML experiments / autoresearch / run overnight research, (2) check research agent status or progress, (3) view experiment results or leaderboard, (4) stop or steer a research agent, (5) set up autoresearch for the first time. NOT for: general coding, non-ML research, machines without GPU, or if data prep hasn't been run yet."
metadata:
  {
    "openclaw":
      {
        "emoji": "🔬",
        "requires": { "bins": ["uv", "git"] },
        "suggests": { "bins": ["nvidia-smi"] },
      },
  }
---

# Litmus — Parallel Autonomous ML Research Agents

Spawn multiple OpenClaw subagents that run ML experiments indefinitely in parallel. Modelled on
Karpathy's autoresearch: each subagent modifies `train.py`, runs a fixed 5-minute GPU training
budget, checks `val_bpb`, keeps improvements, reverts failures — and loops forever. Agents share
discoveries so they build on each other in real time.

All agents are **native OpenClaw subagents** — no external CLI processes. Managed with
`sessions_spawn`, `subagents`, and `sessions_yield`.

---

## First-Time Setup

Run once to clone the engine and prepare training data:

```bash
git clone https://github.com/openclaw-community/litmus ~/.litmus
bash ~/.litmus/scripts/setup.sh
```

Setup clones Karpathy's autoresearch harness, installs Python deps via `uv`, downloads training
data (~1 GB), and creates the shared discoveries directory. **Wait for it to finish before starting
agents.**

---

## Starting Research Agents

### Step 1 — Prepare agent workspaces

```bash
bash ~/.litmus/scripts/prepare-agents.sh --agents 4 --templates architecture,optimizer,general,general
```

This creates isolated working directories under `~/.litmus/agents/` — one per agent —
with a customised `program.md` (research focus + agent identity injected).

### Step 2 — Spawn the research subagents

For each agent (e.g. 4 agents), call `sessions_spawn`:

```
sessions_spawn
  task: "You are autonomous ML research agent 1 of 4. Read program.md in your working directory
         and begin the research loop immediately. Loop forever — you will never be asked to stop by
         a human mid-run. Your working directory already contains train.py, prepare.py, and a
         customised program.md. Start with the baseline run, then iterate."
  runtime: "subagent"
  mode: "session"
  agentId: "research-arch-1"
  cwd: "~/.litmus/agents/arch-1"

sessions_spawn
  task: "You are autonomous ML research agent 2 of 4. Read program.md in your working directory
         and begin the research loop immediately. Loop forever."
  runtime: "subagent"
  mode: "session"
  agentId: "research-opt-2"
  cwd: "~/.litmus/agents/opt-2"

# ... repeat for agents 3 and 4

sessions_yield message: "✅ 4 research agents spawned. Running overnight — I'll notify you on
                          new discoveries. Ask me 'how are my agents doing?' any time."
```

### Research Focus Templates

| Template | What the agent explores |
|---|---|
| `general` | Anything — model, optimizer, hyperparams |
| `architecture` | DEPTH, ASPECT_RATIO, HEAD_DIM, WINDOW_PATTERN |
| `optimizer` | LR values, schedules, Muon/AdamW tuning |
| `regularization` | Weight decay, gradient clipping, softcap |
| `tokenization` | Vocab size, sequence length, packing |

---

## Checking Agent Status

```
subagents action: "list"
```

This shows all running research agents, how long they've been running, and their last activity.
To see experiment counts and best `val_bpb` per agent:

```bash
bash ~/.litmus/scripts/status.sh
```

---

## Viewing Results (Leaderboard)

```bash
bash ~/.litmus/scripts/results.sh --top 10
```

Prints a ranked table across all agents: `val_bpb`, agent ID, description, commit hash.

---

## Steering an Agent Mid-Run

You can redirect what an agent is exploring without restarting it:

```
subagents action: "steer"
  target: "research-arch-1"
  message: "You've been exploring depth and width well. Now pivot: focus exclusively on
            the WINDOW_PATTERN — try all combinations of S/L over 4 layers and measure which
            attention pattern is most efficient for this model size."
```

Agents receive steering messages and adapt their next experiment accordingly.

---

## Stopping Agents

```
# Stop all research agents
subagents action: "kill" target: "all"

# Stop a specific agent
subagents action: "kill" target: "research-arch-1"
```

---

## Auto-Notifications

When a research agent achieves a new **global best** `val_bpb` across all agents, it sends an
OpenClaw system event — you'll be notified on Telegram immediately without polling:

> 🔬 Agent research-arch-1: new best val_bpb 0.9812 — increased DEPTH 8→10, MFU improved to 44%

---

## What Each Research Agent Does

Per experiment iteration (loops indefinitely):

1. Reads `results.tsv` + `experiment_log.md` — full experiment history is its memory
2. Reads `~/.litmus/shared/discoveries.md` — sees wins from other parallel agents
3. Writes a **hypothesis** (what it's trying and why) to `experiment_log.md`
4. Edits `train.py` with the experiment
5. `git commit` → `uv run train.py > run.log 2>&1` (5-minute training run)
6. Reads `val_bpb` from output
7. **Keeps** commit if improved, **reverts** with `git reset HEAD~1 --hard` if not
8. Logs experiment to `results.tsv` (untracked) and `experiment_log.md`
9. If new global best: appends to `shared/discoveries.md`, sends you an OpenClaw notification
10. Immediately begins the next iteration — no human confirmation needed

At ~12 experiments/hour per agent:
- **2 agents = ~200 experiments overnight**
- **4 agents = ~400 experiments overnight**

---

## Rules

1. Never start research agents in your `~/.openclaw/` workspace — always use `~/.litmus/agents/`
2. Don't manually edit files in an agent's working directory while it's running
3. Each agent gets one GPU via `CUDA_VISIBLE_DEVICES` (set in `prepare-agents.sh`)
4. If you have fewer GPUs than agents, agents share (slower but functional)
5. Run `setup.sh` before first use — data prep is required
