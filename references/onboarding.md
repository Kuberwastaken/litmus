# Litmus Onboarding

Run this when the user asks to set up Litmus for the first time — or when they say something like
"install Litmus", "set up Litmus on this machine", or "get autoresearch running".

---

## Step 1 — System check

Run these silently before talking to the user.

**GPU:**
```bash
nvidia-smi --query-gpu=index,name,memory.total --format=csv,noheader 2>/dev/null
```

**Dependencies:**
```bash
uv --version 2>/dev/null && echo "uv ok" || echo "uv missing"
git --version 2>/dev/null && echo "git ok" || echo "git missing"
claude --version 2>/dev/null && echo "claude ok" || echo "claude missing"
```

**Interpret GPU output:**
| VRAM / count | Suggested agents |
|---|---|
| No GPU / command not found | Block — tell user Litmus requires an NVIDIA GPU |
| 1 GPU < 8 GB | 1 agent (warn: slow) |
| 1 GPU 8–16 GB | 1–2 agents |
| 1 GPU 16–24 GB | 2–3 agents |
| 1 GPU > 24 GB, or 2 GPUs | 3–4 agents |
| 3+ GPUs | 1 agent per GPU |

If `uv` is missing: block — tell the user to install it first:
`curl -LsSf https://astral.sh/uv/install.sh | sh`

Note whether `claude` CLI is available — it affects the runtime recommendation below.

---

## Step 2 — Config conversation

Present all defaults in a single message so the user can say "looks good, start" without answering
anything. Only go deeper if they want to change something.

Template for the opening message:

---

> Here's what I'd configure for your machine. Say **"go"** to use all defaults, or tell me what
> to change.
>
> **Your system:** [GPU name] ([VRAM]) × [count] — [N] agents recommended
>
> **Timing**
> - Timezone: *ask — no default*
> - Leisure window (paper reading + thinking): **03:00–06:00** local time
> - Morning digest delivered: **08:00**
> - Director check-in: every **2 hours** during research hours
>
> **Agents & compute**
> - Number of agents: **[GPU-based recommendation]**
> - Experiment time budget: **5 min** per run (standard)
> - Runtime: **native subagents** (OpenClaw sessions_spawn) ← recommended
>   *(Claude Code sessions also available — [available/not found on this machine])*
>
> **Research focus**
> - Templates: **[recommended based on agent count]**
>   *(architecture · optimizer · regularization · general — mix as needed)*
> - Custom research goal: *none* — agents explore freely
> - Areas to skip: *none*
>
> **Leisure intensity**
> - arxiv searches per night: **3**, up to **5 papers** each
> - Moonshot hypotheses generated: **5**
> - Contradiction analysis: **on**
>
> **Notifications**
> - New global best: **on** (immediate ping)
> - Agent crash: **on**
> - Stagnation alerts: **off**
>
> What's your timezone, and anything you'd like to change?

---

### Config questions — go deeper only if the user asks

#### Timing

| Setting | Default | Options |
|---|---|---|
| Leisure start | 03:00 | Any local time — pick a quiet window when GPU is idle |
| Leisure end | 06:00 | Must leave ≥ 1h for dawn session |
| Digest delivery | 08:00 | Any time; earlier = shorter overnight window |
| Director interval | 2h | 1h (more responsive), 4h (less overhead) |
| Watchdog interval | 30 min | 15 min (faster alerts), 60 min (lighter) |

#### Agents & compute

| Setting | Default | Notes |
|---|---|---|
| Agent count | GPU-based | Each agent needs ~4 GB VRAM for small LM training |
| Time budget | 300s (5 min) | 180s = fast iteration; 600s = more signal per run |
| GPU assignment | auto | Or explicit: "agent 1 on GPU 0, agent 2 on GPU 1" |

**Runtime mode:**
- `subagents` (default, recommended) — native OpenClaw `sessions_spawn`. Lifecycle managed by
  `subagents` tool. Steer, list, kill work out of the box. No extra setup.
- `claude-code` — spawns persistent Claude Code sessions. Better if the user wants isolated
  terminal-level control or is running Litmus outside of an OpenClaw session. Requires `claude`
  CLI installed. If not found on this machine, don't offer it.

#### Research focus

**Templates** — pick one per agent, or let the user describe their goal in plain language and
map it yourself:
- `architecture` — depth, aspect ratio, head dim, attention window patterns (SLSL/LSLS/etc)
- `optimizer` — per-matrix learning rates, schedule shape, Muon vs AdamW, optimizer internals
- `regularization` — softcap, gradient clipping, weight decay, residual scaling, norm structure
- `general` — open-ended; tries anything; good for combinatorial experiments

Recommended mixes:
- 1 agent: `general`
- 2 agents: `architecture, general`
- 3 agents: `architecture, optimizer, general`
- 4 agents: `architecture, optimizer, regularization, general`

**Custom goal** (optional) — user can say something like:
> "I want to focus on attention mechanisms and anything related to small model efficiency"

Write this verbatim into the agent's `program.md` as a top-level goal. It doesn't replace the
template; it supplements it.

**Areas to avoid** (optional) — user can say:
> "Don't touch tokenization, don't experiment with vocab size"

Write these as explicit constraints in each agent's `program.md`.

#### Leisure intensity

| Level | arxiv searches | Papers per search | Moonshots | Use when |
|---|---|---|---|---|
| light | 2 | 3 | 3 | Short leisure window (< 2h) or limited tokens |
| standard | 3 | 5 | 5 | Default — good balance |
| deep | 5 | 8 | 10 | Long leisure window, want thorough nightly review |

The user can also just say "light", "standard", or "deep" — map it to the numbers above.

#### Notifications

- `onNewGlobalBest` (default: on) — immediate ping any time an agent sets a new all-time best
- `onCrash` (default: on) — ping if a worker session dies unexpectedly
- `onStagnation` (default: off) — ping when all agents plateau for > 3 hours
- `onLeisureComplete` (default: off) — brief ping at 06:00 summarising overnight ideas

---

## Step 3 — Write config

Once you have the user's answers, write `~/.litmus/config.json`. Start from the defaults in
`{baseDir}/configs/default.json` and overwrite with the user's choices.

Example:
```json
{
  "schedule": {
    "timezone": "Europe/London",
    "leisureStart": "03:00",
    "leisureEnd": "06:00",
    "digestTime": "08:00",
    "directorIntervalHours": 2,
    "watchdogIntervalMinutes": 30
  },
  "compute": {
    "agents": 3,
    "timeBudgetSeconds": 300,
    "gpuAssignment": "auto"
  },
  "research": {
    "templates": ["architecture", "optimizer", "general"],
    "focusAreas": ["attention mechanisms", "small model efficiency"],
    "avoidAreas": [],
    "customGoal": "Focus on attention mechanisms and small model efficiency."
  },
  "leisure": {
    "intensity": "standard",
    "arxivSearchesPerSession": 3,
    "papersPerSearch": 5,
    "moonshotHypotheses": 5,
    "contradictionAnalysis": true
  },
  "notifications": {
    "onNewGlobalBest": true,
    "onStagnation": false,
    "onCrash": true,
    "onLeisureComplete": false
  },
  "runtime": {
    "mode": "subagents",
    "claudeCodePath": "claude"
  }
}
```

---

## Step 4 — Run setup

```bash
bash {baseDir}/scripts/setup.sh
```

This clones the training harness to `~/.litmus/harness/`, runs `uv sync`, and downloads ~1 GB of
training data. Tell the user this takes ~5 minutes.

Skip if `~/.litmus/harness/.git` already exists — say so and continue.

---

## Step 5 — Prepare agent workspaces

Read agent count, templates, and time budget from the config you wrote. Pass them to the script:

```bash
bash {baseDir}/scripts/prepare-agents.sh \
  --agents 3 \
  --templates architecture,optimizer,general \
  --time-budget 300
```

The script will print the exact `sessions_spawn` (or `claude` CLI) commands for each agent.
If `customGoal` or `avoidAreas` are set, append them as text to each agent's `program.md` after
the script runs:

```bash
echo "\n## Research Goal\n$CUSTOM_GOAL" >> ~/.litmus/agents/<id>/program.md
echo "\n## Do Not Explore\n$AVOID_AREAS" >> ~/.litmus/agents/<id>/program.md
```

---

## Step 6 — Spawn research agents

**Subagents mode** (default):

```
sessions_spawn
  task: "You are autonomous ML research agent 1 of 3. Read program.md in your working directory
         and begin the research loop immediately. Loop forever."
  runtime: "subagent"
  mode: "session"
  agentId: "litmus-worker-arch-1"
  cwd: "~/.litmus/agents/arch-1"
```

Repeat for each agent.

**Claude Code mode** (if runtime.mode == "claude-code"):

```bash
claude --session-id "litmus-worker-arch-1" \
       --cwd ~/.litmus/agents/arch-1 \
       --print "Read program.md and run the research loop forever." &
```

Repeat for each agent. Note PIDs for manual management (`subagents` tool won't manage these).

After spawning all agents:
```
sessions_yield message: "Research agents are running. I'll send you a digest at 08:00."
```

---

## Step 7 — Register cron jobs

Read timezone from config. Adjust leisure/dawn/digest times from config if non-default.

```bash
bash {baseDir}/scripts/setup-cron.sh --timezone "Europe/London"
```

The script prints 5 cron job definitions. Run each `cron action:"add"` call.

If the user changed `directorIntervalHours` or `watchdogIntervalMinutes` from defaults, manually
adjust the cron expressions before registering.

---

## Step 8 — Confirm and yield

```
✅ Litmus is running.

3 agents: litmus-worker-arch-1 (architecture), litmus-worker-opt-2 (optimizer), litmus-worker-gen-3 (general)
Leisure at 03:00 → Dawn at 06:00 → Digest at 08:00 (Europe/London)
Director checks in every 2h.

Config saved at ~/.litmus/config.json — edit any time and restart to apply changes.

"How are the agents doing?" → status
"Show me results" → leaderboard
"Stop everything" → kills all agents and disables cron
```

---

## Tone guidelines

- Present all defaults upfront — let "go" be a valid answer.
- Be specific on GPU assessment. "Your 4090 can comfortably run 3 agents" not "it depends."
- For the runtime choice, recommend subagents clearly. Only mention claude-code if `claude` is installed.
- Don't explain the research loop — that's in SKILL.md. Onboarding is about config.
- If setup was run before, say so and skip the download step.
