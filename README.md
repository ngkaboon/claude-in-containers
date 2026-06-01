# Claude Code in Containers

Run Claude Code autonomously inside an isolated Docker container to implement features on a branch — without ever touching your host system or merging to main.

## What it does

1. Clones your repo into a temporary directory
2. Starts an interactive Claude session so you can authenticate once
3. Re-launches in autonomous (`--dangerously-skip-permissions`) mode with your feature description
4. Claude follows the workflow in `CLAUDE.md`: pulls main, creates a `feat/<name>` branch, implements the feature, runs tests, commits, pushes, and opens a draft PR
5. Workspace is deleted from the host when the container exits

## Prerequisites

| Requirement | Notes |
|---|---|
| Docker | Running on the host |
| SSH key | `~/.ssh/id_ed25519` (or RSA) authorised on GitHub |
| `~/claude-config/` directory | Created automatically on first run; stores Claude auth across runs |
| `ANTHROPIC_API_KEY` | Set in your shell, or Claude will prompt you to log in interactively |

## Quick start

### Option A — `run.sh`

```bash
chmod +x run.sh
./run.sh git@github.com:user/repo.git "add a login page with email and password"
```

The script will:
- Build the image (first run only)
- Clone the repo into a temp dir
- Drop you into an interactive Claude session (authenticate if needed)
- Re-run autonomously with your feature description

### Option B — Docker Compose

```bash
export REPO_DIR=/path/to/your/already-cloned/repo
export FEATURE="add a login page with email and password"
docker compose run --rm claude
```

Or create a `.env` file:

```dotenv
REPO_DIR=/home/you/projects/myapp
FEATURE=add a login page with email and password
ANTHROPIC_API_KEY=sk-ant-...
```

Then run:

```bash
docker compose run --rm claude
```

## What the container has access to

| Resource | Access |
|---|---|
| `/workspace` | The cloned repo (bind-mounted) |
| `~/.ssh` | Read-only — used only for `git push` / `gh` |
| `~/claude-config` | Read-write — persists Claude auth tokens |
| Internet | Bridge network (outbound only) |
| Docker socket | **None** |
| Host filesystem beyond the above | **None** |

## Security notes

- **No Docker socket** is mounted, so the container cannot spawn sibling containers or escape to the host.
- **SSH keys are read-only** — Claude can use them for auth but cannot modify or exfiltrate them through the filesystem mount.
- **`--cap-drop ALL`** removes all Linux capabilities; `--no-new-privileges` prevents privilege escalation.
- Claude is constrained by `CLAUDE.md` to never merge to main or force-push.
- The cloned workspace is a throwaway temp directory — your original repo on disk is untouched.

## Customising the workflow

Edit `CLAUDE.md` to change what Claude does inside the container — e.g. require a specific test command, enforce a commit message format, or add linting steps.

## File overview

```
Dockerfile          Container image definition
run.sh              One-shot helper script
docker-compose.yml  Compose alternative to run.sh
CLAUDE.md           Workflow instructions baked into the image
README.md           This file
```
