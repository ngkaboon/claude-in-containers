#!/usr/bin/env bash
set -euo pipefail

REPO_URL="${1:-}"
if [[ -z "$REPO_URL" ]]; then
  echo "Usage: $0 <repo-url>"
  echo " Example: $0 git@github.com:user/repo.git"
  exit 1
fi


IMAGE="claude-code-sandbox"
REPO_NAME="$(basename "$REPO_URL" .git)"
SANDBOX_ROOT="${SANDBOX_ROOT:-$HOME/.claude-sandboxes}"
mkdir -p "$SANDBOX_ROOT"

# All three dirs are ephemeral — created fresh each session, deleted on exit.
WORK_DIR="$(mktemp -d "$SANDBOX_ROOT/${REPO_NAME}-XXXX")"
CLAUDE_DIR="$SANDBOX_ROOT/.claude-container"
CLAUDE_JSON="$SANDBOX_ROOT/.claude-container.json"
mkdir -p "$CLAUDE_DIR"
touch "$CLAUDE_JSON"  # ensure file exists before mounting

cleanup() {
  echo "==> Cleaning up..."
  rm -rf "$WORK_DIR" 
}
trap cleanup EXIT

echo "==> Building image..."
docker build -t "$IMAGE" "$(dirname "$0")"

echo "==> Cloning $REPO_URL..."
git clone "$REPO_URL" "$WORK_DIR"

# Rewrite SSH remote to HTTPS so the container can push without SSH keys
git -C "$WORK_DIR" remote set-url origin \
  "$(git -C "$WORK_DIR" remote get-url origin | sed 's|git@github.com:|https://github.com/|')"

echo ""
echo "==> Starting sandbox (changes will be in $WORK_DIR when you exit)..."
echo ""

docker run -it --rm \
  -v "$WORK_DIR:/workspace" \
  -v "$CLAUDE_DIR:/home/claude/.claude" \
  -v "$CLAUDE_JSON:/home/claude/.claude.json" \
  --user "$(id -u):$(id -g)" \
  -e "GH_TOKEN=${GH_TOKEN:-}" \
  -e "GITHUB_TOKEN=${GH_TOKEN:-}" \
  -e HOME=/home/claude \
  -w /workspace \
  --entrypoint bash \
  "$IMAGE" -c 'gh auth setup-git 2>/dev/null; exec bash -i'

