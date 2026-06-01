#!/usr/bin/env bash
set -euo pipefail

REPO_URL="${1:-}"
FEATURE_DESCRIPTION="${2:-}"

if [[ -z "$REPO_URL" || -z "$FEATURE_DESCRIPTION" ]]; then
  echo "Usage: $0 <repo-url> <feature-description>"
  echo "  Example: $0 git@github.com:user/repo.git \"add login feature\""
  exit 1
fi

IMAGE="claude-code-sandbox"
REPO_NAME="$(basename "$REPO_URL" .git)"
WORK_DIR="$(mktemp -d "/tmp/claude-sandbox-${REPO_NAME}-XXXX")"
SSH_DIR="$HOME/.ssh"
CLAUDE_CONFIG_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"

# --- Auth pre-flight ---
# Claude Code can't open a browser inside a container, so auth must be
# established before the container starts. Two options:
#   1. ANTHROPIC_API_KEY is set in the environment
#   2. ~/.claude (or $CLAUDE_CONFIG_DIR) contains credentials from a prior
#      `claude` login on the host machine
if [[ -z "${ANTHROPIC_API_KEY:-}" ]]; then
  if [[ ! -d "$CLAUDE_CONFIG_DIR" ]] || [[ -z "$(ls -A "$CLAUDE_CONFIG_DIR" 2>/dev/null)" ]]; then
    echo "ERROR: No Claude credentials found."
    echo ""
    echo "Choose one of:"
    echo "  a) Set ANTHROPIC_API_KEY in your shell:"
    echo "       export ANTHROPIC_API_KEY=sk-ant-..."
    echo ""
    echo "  b) Authenticate on the host machine first:"
    echo "       claude   # opens browser OAuth flow"
    echo "     This populates ~/.claude, which is then mounted read-only into the container."
    exit 1
  fi
  echo "==> Using ~/.claude credentials from host."
else
  echo "==> Using ANTHROPIC_API_KEY."
fi

cleanup() {
  echo "Cleaning up workspace $WORK_DIR ..."
  rm -rf "$WORK_DIR"
}
trap cleanup EXIT

echo "==> Building image ..."
docker build -t "$IMAGE" "$(dirname "$0")"

echo "==> Cloning $REPO_URL into $WORK_DIR ..."
git clone "$REPO_URL" "$WORK_DIR"

PROMPT="Read /home/claude/CLAUDE.md for workflow instructions, then implement the following:

$FEATURE_DESCRIPTION"

echo ""
echo "==> Starting autonomous run ..."
docker run --rm -i \
  -v "$WORK_DIR:/workspace" \
  -v "$SSH_DIR:/home/claude/.ssh:ro" \
  -v "$CLAUDE_CONFIG_DIR:/home/claude/.claude:ro" \
  -e "ANTHROPIC_API_KEY=${ANTHROPIC_API_KEY:-}" \
  -e "GH_TOKEN=${GH_TOKEN:-}" \
  -w /workspace \
  --network bridge \
  --cap-drop ALL \
  --security-opt no-new-privileges \
  "$IMAGE" \
  --dangerously-skip-permissions \
  --print "$PROMPT"
