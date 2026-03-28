# Litmus — Run a Parallel Autonomous ML Research Organization on your OpenClaw instance.

<p align="center">
  <img src="assets/banner.png" alt="Litmus">
</p>

<p align="center">
  <a href="https://github.com/kuberwastaken/litmus/actions/workflows/deploy-site.yml"><img src="https://img.shields.io/github/actions/workflow/status/kuberwastaken/litmus/deploy-site.yml?branch=main&style=for-the-badge" alt="Deploy status"></a>
  <a href="package.json"><img src="https://img.shields.io/badge/version-0.1.0-ff4500?style=for-the-badge" alt="Version"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT--0-blue?style=for-the-badge" alt="MIT-0 License"></a>
  <a href="https://clawhub.ai/kuberwastaken/litmus"><img src="https://img.shields.io/badge/OpenClaw-skill-8a2be2?style=for-the-badge" alt="ClawHub skill"></a>
</p>

**Litmus** is an [OpenClaw](https://github.com/openclaw/openclaw) skill that turns your always-on GPU machine into a self-directing ML research lab. Multiple native subagents run experiments overnight, a Director steers them every two hours, a circadian rhythm shifts agents into creative thinking at 3am, and a research narrative lands in your chat by 8am.

Built on [Karpathy's autoresearch](https://github.com/karpathy/autoresearch). Everything is a native `sessions_spawn` subagent — no external CLI processes, no PID files.

[Website](https://litmus.kuber.studio) · [Docs](https://litmus.kuber.studio/docs) · [ClawHub](https://clawhub.ai/kuberwastaken/litmus) · [autoresearch](https://github.com/karpathy/autoresearch) · [OpenClaw](https://github.com/openclaw/openclaw)

Install by asking your OpenClaw agent:
> **"Install https://clawhub.ai/kuberwastaken/litmus and set it up for my machine"**

Your agent checks your GPU, asks a few config questions, spawns workers, and registers cron jobs — all in one conversation.

---

## What Litmus does that autoresearch doesn't

| Feature | autoresearch | Litmus |
|---|---|---|
| Parallel agents | 1 | 2–8 workers, each isolated workspace |
| Cross-agent learning | — | shared `discoveries.md`, `anomalies.md` |
| Active direction | — | Director cron every 2h |
| Stagnation response | — | pivot · cross-pollinate · alert |
| Creative thinking | — | leisure mode 03:00–06:00 |
| Paper-grounded ideas | — | arxiv scan → experiment queue |
| Morning briefing | — | digest to your Telegram at 08:00 |
| Setup | Manual | Conversational |

---

## Architecture

```
YOU ──▶ OpenClaw agent
             │
             ├── sessions_spawn ──▶ worker-arch-1 ──┐
             ├── sessions_spawn ──▶ worker-opt-2  ──┤──▶ ~/.litmus/shared/
             ├── sessions_spawn ──▶ worker-gen-3  ──┘       discoveries.md
             └── sessions_yield                              anomalies.md
                                                             moonshot-ideas.md
Director (cron · every 2h, 06:00–03:00)
  └── reads all results.tsv → steers workers, cross-pollinates, assigns anomalies

03:00 ── litmus-leisure ── arxiv scan · contradiction analysis · moonshot hypotheses
06:00 ── litmus-dawn    ── triage ideas · write morning-queue · wake workers
08:00 ── litmus-digest  ─────────────────────────────────────▶ YOUR TELEGRAM
```

---

## Cron Layer

| Job | Schedule | Role |
|---|---|---|
| `litmus-director` | Every 2h, 06:00–03:00 | Reviews results, steers workers, anomaly triage |
| `litmus-leisure` | 03:00 daily | Switches workers to thinking mode, reads arxiv, writes moonshots |
| `litmus-dawn` | 06:00 daily | Wakes workers, triages overnight ideas, writes morning-queue |
| `litmus-watchdog` | Every 30 min | Liveness check, hung worker detection, plateau alerts |
| `litmus-digest` | 08:00 daily | Morning research narrative → delivered to your chat |

---

## Configuration

Onboarding sets up `~/.litmus/config.json`. Key options:

| Category | Setting | Default |
|---|---|---|
| Timing | timezone | *ask* |
| Timing | leisure window | 03:00–06:00 |
| Timing | digest time | 08:00 |
| Compute | agent count | GPU-based |
| Compute | experiment budget | 300s (5 min) |
| Research | templates | architecture, general |
| Research | custom goal | none |
| Leisure | intensity | standard (3 searches · 5 papers · 5 moonshots) |
| Runtime | mode | subagents *(or claude-code)* |

Defaults live in [`configs/default.json`](configs/default.json).

---

## Managing Agents

```bash
# Status — experiment counts, best val_bpb, keep rate per worker
bash {baseDir}/scripts/status.sh

# Leaderboard — cross-agent top results
bash {baseDir}/scripts/results.sh --top 10
```

```
# Steer a worker mid-run (no restart)
subagents action:"steer" target:"litmus-worker-arch-1"
  message:"Stop refining DEPTH. Focus on WINDOW_PATTERN — SLSL and LSLS haven't been tried."

# Stop everything
subagents action:"kill" target:"all"
```

Or just tell your agent: `"How are my Litmus agents doing?"` / `"Stop all Litmus agents"`.

---

## What Agents Write Overnight

| File | Written by | Contents |
|---|---|---|
| `~/.litmus/shared/discoveries.md` | Workers | Confirmed improvements with mechanistic explanation |
| `~/.litmus/shared/anomalies.md` | Workers + Director | Unexpected results flagged for investigation |
| `~/.litmus/shared/moonshot-ideas.md` | Leisure cron | Speculative hypotheses from overnight thinking |
| `~/.litmus/shared/morning-queue.md` | Dawn cron | Per-worker experiment assignments for today |
| `~/.litmus/shared/midnight-reflections.md` | Leisure cron | Freeform research narrative |

---

## Research Templates

| Template | Focus |
|---|---|
| `architecture` | Depth, aspect ratio, head dim, WINDOW_PATTERN (SLSL/LSLS/etc) |
| `optimizer` | Per-matrix learning rates, schedule shape, Muon vs AdamW |
| `regularization` | Softcap, gradient clipping, weight decay, residual scaling |
| `general` | Open-ended — combinatorial, tries anything |

---

## Requirements

- **OS**: Linux or macOS (Windows not supported)
- **GPU**: NVIDIA with CUDA
- **`uv`**: `curl -LsSf https://astral.sh/uv/install.sh | sh`
- **`git`**: for experiment version control

See [INSTALL.md](INSTALL.md) for full details.

---

## License

MIT-0 — do whatever you want with it.
