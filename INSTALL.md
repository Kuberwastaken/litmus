# Installing Litmus

## Via ClawHub (recommended)

Ask your OpenClaw agent:
> "Install the litmus skill"

Or from the CLI:
```bash
npx clawhub install litmus
```

## Manual install

```bash
git clone https://github.com/kuberwastaken/litmus ~/.openclaw/skills/litmus
```

## Requirements

- **GPU**: NVIDIA GPU with CUDA (required for training runs)
- **`uv`**: Python package manager — `curl -LsSf https://astral.sh/uv/install.sh | sh`
- **`git`**: For experiment version control
- **`nvidia-smi`**: Recommended for GPU detection (usually bundled with CUDA drivers)
- OS: Linux or macOS (Windows not supported)

## First-time data setup

After installing the skill, run setup once to download training data (~1 GB):

```bash
bash {baseDir}/scripts/setup.sh
```

This clones Karpathy's [autoresearch](https://github.com/karpathy/autoresearch) training harness,
installs Python deps via `uv`, and prepares the dataset. Takes ~5 minutes on a good connection.

## Uninstall

```bash
npx clawhub uninstall litmus
rm -rf ~/.litmus   # removes all runtime state, agent workspaces, and results
```
