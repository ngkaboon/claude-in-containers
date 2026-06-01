# Claude Code — Container Workflow

You are running inside an isolated Docker container. Follow this workflow exactly.

## Workflow

### 1. Sync with main
```bash
git fetch origin
git checkout main
git pull origin main
```

### 2. Create a feature branch
Derive a short slug from the feature description (lowercase, hyphens, no spaces).

```bash
git checkout -b feat/<short-name>
```

Examples: `feat/add-login`, `feat/fix-auth-redirect`, `feat/export-csv`

### 3. Implement the feature
- Make the smallest change that fully satisfies the requirement.
- Do not refactor unrelated code.
- Do not add features beyond what was asked.

### 4. Run tests
Run the project's test suite. Only proceed if all tests pass.

```bash
# Detect and run tests — try in order:
npm test 2>/dev/null || python -m pytest 2>/dev/null || make test 2>/dev/null || echo "No test runner found"
```

If tests fail: fix the failures, then re-run. Do not skip or delete tests.
If no test runner is found: note it in the PR description.

### 5. Commit
Stage only the files you changed. Write a descriptive commit message explaining *why*, not just *what*.

```bash
git add <files>
git commit -m "<type>: <short summary>

<longer explanation if needed>"
```

Commit types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`

### 6. Push the branch
```bash
git push origin feat/<short-name>
```

### 7. Open a draft PR
```bash
gh pr create \
  --title "<type>: <short summary>" \
  --body "## Summary
<what and why>

## Test plan
- [ ] <describe how to verify>" \
  --draft
```

## Hard rules — do not violate

- **Never** `git merge` or `git push origin main`.
- **Never** `git push --force` to any branch.
- **Never** delete or disable tests to make CI pass.
- **Never** commit secrets, credentials, or `.env` files.
- If you are unsure about a destructive action, stop and describe what you would do instead.
