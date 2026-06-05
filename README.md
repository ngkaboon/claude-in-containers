# Claude Code in Containers

Run Claude Code inside an isolated Docker container with your repo pre-cloned — without touching your host system or merging to main.

## What it does

1. Clones your repo into a temporary directory under `~/.claude-sandboxes/`
2. Drops you into an interactive bash shell inside the container
3. You run `claude` yourself — interactively, with the workflow in `CLAUDE.md` available at `/home/claude/CLAUDE.md`
4. The cloned workspace is deleted when you exit; Claude credentials persist for future sessions

## Quick start

```bash
chmod +x run.sh
./run.sh git@github.com:user/repo.git
```

Inside the container:

```bash
claude   # starts Claude Code interactively
```

On first run you will be prompted to log in (browser OAuth). Credentials are stored in `~/.claude-sandboxes/.claude-container` on the host and remounted on every subsequent run — so you only log in once.

## Prerequisites

| Requirement | Notes |
|---|---|
| Docker | Running on the host |
| `GH_TOKEN` | GitHub personal access token with `repo` scope — needed for `git push` and `gh` |

## Authentication

Claude credentials live in `~/.claude-sandboxes/.claude-container` (created automatically). They are bind-mounted read-write into the container, so logging in once inside the container persists across sessions.

On first use, run `claude` inside the container and follow the browser OAuth prompt. No host-side setup is required.

If you prefer an API key, set it inside the container session:

```bash
export ANTHROPIC_API_KEY=sk-ant-...
claude
```

## What the container has access to

| Resource | Access |
|---|---|
| `/workspace` | Cloned repo (bind-mounted, read-write) |
| `~/.claude-sandboxes/.claude-container` | Read-write — persists Claude auth between runs |
| Internet | Default bridge network (outbound only) |
| Docker socket | **None** |
| Host SSH keys | **None** |
| Host filesystem beyond the above | **None** |

## Security notes

- **No Docker socket** is mounted — the container cannot spawn sibling containers or escape to the host.
- **No SSH keys are mounted** — the container has no access to host credentials.
- Claude is constrained by `CLAUDE.md` to never merge to main or force-push.
- The cloned workspace is deleted on exit — your original repo on disk is untouched.

## Customising the workflow

Edit `CLAUDE.md` to change what Claude does inside the container — e.g. require a specific test command, enforce a commit message format, or add linting steps. The file is baked into the image at `/home/claude/CLAUDE.md`.

## Environment variables

| Variable | Default | Purpose |
|---|---|---|
| `SANDBOX_ROOT` | `~/.claude-sandboxes` | Where temp workspaces and credentials are stored |
| `GH_TOKEN` | _(required for push)_ | Used by `gh` and injected into git's credential helper for HTTPS pushes |

## Docker Compose (future)

`docker-compose.yml` is scaffolded for a future **non-interactive** mode where you supply `REPO_DIR` and `FEATURE` and Claude implements the feature unattended. It is not yet active — use `run.sh` for now.

## File overview

```
Dockerfile          Container image definition
run.sh              Interactive sandbox launcher
docker-compose.yml  Future non-interactive workflow (not yet active)
CLAUDE.md           Workflow instructions baked into the image
README.md           This file
```
