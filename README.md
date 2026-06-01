# Claude Code in Containers

Run Claude Code autonomously inside an isolated Docker container to implement features on a branch — without ever touching your host system or merging to main.

## What it does

1. Clones your repo into a temporary directory on the host
2. Runs Claude Code non-interactively with `--dangerously-skip-permissions`
3. Claude follows the workflow in `CLAUDE.md`: pulls main, creates a `feat/<name>` branch, implements the feature, runs tests, commits, pushes, and opens a draft PR
4. Workspace is deleted from the host when the container exits

## Authentication

Claude Code cannot open a browser inside a container, so you must authenticate **on the host machine before running the container**. Two options:

### Option A — API key (simplest)

```bash
export ANTHROPIC_API_KEY=sk-ant-...
```

Pass it in your shell or add it to a `.env` file. The script forwards it to the container.

### Option B — Mount host credentials

Run Claude Code once on your host machine to complete the OAuth flow:

```bash
claude
# Follow the browser login prompt, then exit with /exit
```

This populates `~/.claude` with your session credentials. The script mounts that directory read-only into the container, so no second login is needed.

---

## Prerequisites

| Requirement | Notes |
|---|---|
| Docker | Running on the host |
| SSH key | `~/.ssh/id_ed25519` (or RSA) authorised on GitHub |
| Claude auth | API key **or** `~/.claude` populated by a host login (see above) |

## Quick start

### Option A — `run.sh`

```bash
chmod +x run.sh
./run.sh git@github.com:user/repo.git "add a login page with email and password"
```

The script will:
- Fail early with instructions if no credentials are found
- Build the image (first run only)
- Clone the repo into a temp dir
- Run Claude autonomously with your feature description
- Clean up the temp dir on exit

Override the credentials directory if needed:

```bash
CLAUDE_CONFIG_DIR=/path/to/other/.claude ./run.sh ...
```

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
| `/workspace` | The cloned repo (bind-mounted, read-write) |
| `~/.ssh` | Read-only — used only for `git push` / `gh` |
| `~/.claude` | Read-only — provides auth credentials |
| Internet | Bridge network (outbound only) |
| Docker socket | **None** |
| Host filesystem beyond the above | **None** |

## Security notes

- **No Docker socket** is mounted, so the container cannot spawn sibling containers or escape to the host.
- **SSH keys and Claude credentials are read-only** — the container can use them but cannot modify them.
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
