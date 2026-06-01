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
CLAUDE_CONFIG_DIR="$HOME/claude-config"

# Ensure claude config dir exists so the mount doesn't create it as root-owned
mkdir -p "$CLAUDE_CONFIG_DIR"

cleanup() {
  echo "Cleaning up workspace $WORK_DIR ..."
  rm -rf "$WORK_DIR"
}
trap cleanup EXIT

echo "==> Building image ..."
docker build -t "$IMAGE" "$(dirname "$0")"

echo "==> Cloning $REPO_URL into $WORK_DIR ..."
git clone "$REPO_URL" "$WORK_DIR"

COMMON_ARGS=(
  --rm
  -v "$WORK_DIR:/workspace"
  -v "$SSH_DIR:/home/claude/.ssh:ro"
  -v "$CLAUDE_CONFIG_DIR:/home/claude/.claude"
  -e "ANTHROPIC_API_KEY=${ANTHROPIC_API_KEY:-}"
  -e "GH_TOKEN=${GH_TOKEN:-}"
  -w /workspace
  --network bridge
  --cap-drop ALL
  --security-opt no-new-privileges
  --no-healthcheck
)

# First run: interactive, so the user can authenticate / review the prompt
echo ""
echo "==> Starting interactive session (authenticate if needed, then exit with Ctrl-D or /exit)..."
docker run -it "${COMMON_ARGS[@]}" "$IMAGE" --print-welcome 2>/dev/null || true

# Second run: autonomous YOLO mode with the feature prompt
PROMPT="$(cat <<PROMPT
Read /home/claude/CLAUDE.md for workflow instructions, then implement the following:

$FEATURE_DESCRIPTION
PROMPT
)"

echo ""
echo "==> Starting autonomous run ..."
docker run -i "${COMMON_ARGS[@]}" "$IMAGE" \
  --dangerously-skip-permissions \
  --print "$PROMPT"
