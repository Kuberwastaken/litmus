# litmus

Parallel autonomous ML research agents for OpenClaw. Spawn multiple Claude subagents
that independently experiment with LLM training configurations overnight — each
modifying `train.py`, running 5-minute GPU experiments, evaluating `val_bpb`, and
looping forever.

Based on [Karpathy's autoresearch](https://github.com/karpathy/autoresearch).
Designed for [OpenClaw](https://github.com/openclaw/openclaw) — agents are native
OpenClaw subagents, managed via `sessions_spawn` / `subagents` tools.

## Install the skill

Ask your OpenClaw agent:
> "Install the autoresearch skill from ClawHub"

Or manually place `SKILL.md` in `~/.openclaw/skills/litmus/`.

## Quick start

```
# In your OpenClaw chat (Telegram, etc.):
"Set up autoresearch on this machine"
"Start 4 research agents — 2 on architecture, 2 on optimizer"
"How are my research agents doing?"
"Show me the experiment leaderboard"
"Stop all research agents"
```

## What's in this repo

| File / Dir | Purpose |
|---|---|
| `SKILL.md` | OpenClaw skill — published to ClawHub |
| `program.md` | Research agent task — the "autogpt" loop instructions |
| `templates/` | Research focus overlays injected into program.md |
| `scripts/setup.sh` | One-time setup (clone harness, install deps, prep data) |
| `scripts/prepare-agents.sh` | Create agent workspaces before `sessions_spawn` |
| `scripts/status.sh` | Experiment stats across all agent workspaces |
| `scripts/results.sh` | Cross-agent leaderboard |
| `configs/default.json` | Default configuration |

## Architecture

```
User (Telegram)
    │  "start 4 research agents"
    ▼
OpenClaw main agent
    │  reads SKILL.md
    │  runs: bash prepare-agents.sh --agents 4 --templates arch,arch,opt,opt
    │
    ├─ sessions_spawn agentId:"research-arch-1" cwd:"~/.litmus/agents/arch-1"
    ├─ sessions_spawn agentId:"research-arch-2" cwd:"~/.litmus/agents/arch-2"
    ├─ sessions_spawn agentId:"research-opt-3"  cwd:"~/.litmus/agents/opt-3"
    ├─ sessions_spawn agentId:"research-opt-4"  cwd:"~/.litmus/agents/opt-4"
    │
    └─ sessions_yield  ← yields; agents run independently

Each research subagent (OpenClaw native session):
    reads program.md → loops forever:
        1. read results.tsv + experiment_log.md + shared/discoveries.md
        2. write hypothesis to experiment_log.md
        3. edit train.py
        4. git commit → uv run train.py (5 min)
        5. keep if val_bpb improved, else git reset
        6. log to results.tsv
        7. if new global best: write shared/discoveries.md + notify user
        8. repeat
```

## Research templates

| Template | Focus |
|---|---|
| `general` | Open-ended exploration |
| `architecture` | DEPTH, ASPECT_RATIO, HEAD_DIM, WINDOW_PATTERN |
| `optimizer` | Learning rates, schedules, Muon/AdamW tuning |
| `regularization` | Weight decay, gradient clipping, softcap |
| `tokenization` | Vocab size, sequence length, packing |

## License

MIT
