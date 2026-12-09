# Cloud-Mode.md — Cloud-Sandbox to WSL Git-Bundle Shipping Playbook

This document defines the exact **Cloud-Mode** workflow used to build, test, and ship **Voucha** from an isolated cloud-agent sandbox into a local Windows + WSL2 GitHub workflow with automated CI gating and zero clutter outside the project lab.

---

## Mandatory Rule for Any Agent Adopting This Playbook

> **STOP AND ASK FIRST:** Before customizing or generating scripts from this document for a new project, you **MUST** ask the user **one question**:
>
> **"What are the exact WSL paths of your lab repo and your main code repo (and your Windows Downloads path if different from `/mnt/c/users/<user>/downloads`)?"**
>
> Do **not** guess paths or invent directory names until the user answers.

---

## 1. Repository & Directory Architecture

Every project uses a strict **two-repository** layout where all internal artifacts, downloaded bundles, and temporary git worktrees live **inside the lab directory** (never scattered as sibling folders in `~/Projects`):

```text
~/Projects/
└── <project>-lab/                 # Private / internal lab repo (default branch: main)
    ├── AGENTS.md                  # Hard rules for all agents
    ├── ORCHESTRATOR.md            # Architectural Decision Records (ADRs)
    ├── BUILD_PLAN.md              # Phased roadmap with exit gates
    ├── DESIGN.md                  # Stitch-compatible design system tokens
    ├── MEMORY.md                  # Permanent build log & current state
    ├── FRICTION_LOG.md            # Bugs, wrong assumptions, and fixes
    ├── handoffs/                  # Validation reports & handoff notes
    ├── bundles/                   # [git-excluded] Pending & applied/*.bundle files
    ├── worktrees/                 # [git-excluded] ALL PR worktrees live here
    └── <project>/                 # [git-excluded from lab] Public code repo (default branch: main)
        ├── .github/workflows/ci.yml
        ├── bundles/               # [git-excluded] Pending & applied/*.bundle files
        └── ...                    # Production code & tests
```

### Hard Workspace Rules
1. **Sync Before Any Work (Rule 0):** Before reading, editing, branching, or running commands, `git pull` both `<project>-lab` and `<project>` first.
2. **Main Branch Authority:** Default branch on both repos is `main` (`master` is deleted/disallowed). Only the Orchestrator merges to `main`; all code changes enter `<project>` via feature branches + PRs + passing CI.
3. **Traceable PR Descriptions:** Every code commit on a feature branch must include a structured multi-line commit body (`## Summary`, `## Key Changes`, `## Verification`) so the PR body is populated automatically from git history.
4. **Worktrees Inside Lab Only:** All temporary PR worktrees MUST be created under `$LAB_DIR/worktrees/<branch>` — never outside `$LAB_DIR` (e.g., never `~/Projects/<project>-worktrees`).
5. **Zero Untracked Noise:** Both `bundles/`, `worktrees/`, and the nested `<project>/` folder are excluded locally via `.git/info/exclude` (never dirtying tracked `.gitignore` files).

---

## 2. End-to-End Shipping Loop

### Step A — Cloud Agent (Build, Test & Export Bundles)
1. `git pull --ff-only origin main` on both `<project>-lab` and `<project>`.
2. In `<project>`, branch off `main`: `git checkout -b feat/<phase-name>`.
3. Implement code & unit/integration tests, then run the full local quality gate (`npm run clean && npm run build && npm run typecheck && npm test`).
4. Commit `<project>` with a structured multi-line commit message (title + `## Summary`, `## Key Changes`, `## Verification`).
5. Update `<project>-lab` (`MEMORY.md`, `FRICTION_LOG.md`, `ORCHESTRATOR.md`) on a branch `chore/<phase>-memory-update` and commit.
6. Export and verify incremental git bundles:
   ```bash
   git -C <project> bundle create <project>-phaseN.bundle main..feat/<phase-name>
   git -C <project> bundle verify <project>-phaseN.bundle

   git -C <project>-lab bundle create <project>-lab-phaseN.bundle main..chore/<phase>-memory-update
   git -C <project>-lab bundle verify <project>-lab-phaseN.bundle
   ```
   *(For an empty brand-new repo with 0 commits on `origin`, export `main` directly instead of `main..<branch>`.)*
7. Wrap each `.bundle` in a `.bundle.zip` archive (lossless transport for chat UIs that block raw `.bundle` attachments) and attach both to chat.

### Step B — Human Operator in WSL (1-Command Apply, PR, CI & Auto-Merge)
Download the `.bundle.zip` files in Windows (landing in `/mnt/c/users/<user>/downloads`) and run:

```bash
fetch-<project>-bundles.sh && apply-<project>-bundles.sh
```

What happens automatically:
1. **`fetch-<project>-bundles.sh`** moves any matching `.bundle` or `.bundle*.zip` from Windows Downloads into `$LAB_DIR/bundles/` and `$REPO_DIR/bundles/`, unpacks zips (`unzip` with `python3` fallback), hashes each extracted `.bundle` with `sha256sum`, skips/archives any bundle already recorded in `~/.<project>-applied-bundles.tsv`, and ensures `bundles/`, `worktrees/`, and `<repo_dir_name>/` are listed in `.git/info/exclude`.
2. **`apply-<project>-bundles.sh`**:
   - Scans pending bundles (newest first), auto-skips already-applied SHA-256 hashes.
   - If **1** unapplied bundle exists for a repo, applies it immediately. If **2+** unapplied bundles exist, pauses and presents a numbered picker showing filename, git ref, size, and timestamp (plus a skip option).
   - **For `<project>-lab`:** Syncs `main`, fetches the bundle ref, merges into `main`, pushes `origin main`, records the SHA-256 in state, and archives the bundle into `bundles/applied/`.
   - **For `<project>`:**
     - If `origin/main` does not exist yet (initial bootstrap): pushes `main` and watches the initial GitHub Actions workflow run.
     - Otherwise: hard-syncs local `main` to `origin/main`, fetches the bundle's feature branch, creates an isolated worktree inside **`$LAB_DIR/worktrees/<safe-branch>`**, pushes with `--force-with-lease`, opens (or updates) a PR with the full commit body + diffstat, records state & archives the bundle, polls `statusCheckRollup` every **5 seconds** for up to **5 minutes (300s)** until CI checks register, watches `gh pr checks --watch`, and if CI passes: switches back to `$REPO_DIR`, removes the temporary worktree **before** calling `gh pr merge --merge --delete-branch` (preventing `main is already used by worktree` errors), and resets local `main` to `origin/main`.

---

## 3. Full Script 1: `fetch-voucha-bundles.sh`

Customize `DOWNLOADS_DIR`, `LAB_DIR`, `REPO_DIR`, `STATE_FILE`, and the filename prefixes (`voucha-lab*` / `voucha-*`) after asking the user for their WSL paths.

```bash
#!/usr/bin/env bash
set -euo pipefail

DOWNLOADS_DIR="${DOWNLOADS_DIR:-/mnt/c/users/dell/downloads}"
LAB_DIR="${LAB_DIR:-$HOME/Projects/voucha-lab}"
VOUCHA_DIR="${VOUCHA_DIR:-$HOME/Projects/voucha-lab/voucha}"
STATE_FILE="${STATE_FILE:-$HOME/.voucha-applied-bundles.tsv}"

LAB_BUNDLES="$LAB_DIR/bundles"
VOUCHA_BUNDLES="$VOUCHA_DIR/bundles"
WORKTREE_ROOT="$LAB_DIR/worktrees"

mkdir -p "$LAB_BUNDLES" "$VOUCHA_BUNDLES" "$LAB_BUNDLES/applied" "$VOUCHA_BUNDLES/applied" "$WORKTREE_ROOT"
touch "$STATE_FILE"

ensure_exclude() {
  local repo="$1"
  local pattern="$2"
  local exclude_file="$repo/.git/info/exclude"
  if [ -d "$repo/.git" ]; then
    mkdir -p "$(dirname "$exclude_file")"
    touch "$exclude_file"
    grep -qxF "$pattern" "$exclude_file" || echo "$pattern" >> "$exclude_file"
  fi
}

# Keep bundles/, worktrees/, and nested code repo invisible to git status
ensure_exclude "$LAB_DIR" "bundles/"
ensure_exclude "$LAB_DIR" "worktrees/"
ensure_exclude "$LAB_DIR" "$(basename "$VOUCHA_DIR")/"
ensure_exclude "$VOUCHA_DIR" "bundles/"

hash_file() {
  sha256sum "$1" | awk '{print $1}'
}

is_applied() {
  local sha="$1"
  awk -F'\t' -v h="$sha" '$1 == h { found=1 } END { exit !found }' "$STATE_FILE"
}

unpack_and_dedupe() {
  local src_file="$1"
  local dest_dir="$2"
  local label="$3"
  local tmp_dir
  tmp_dir="$(mktemp -d)"

  if [[ "${src_file,,}" == *.zip ]]; then
    if command -v unzip >/dev/null 2>&1; then
      unzip -o -j "$src_file" -d "$tmp_dir" >/dev/null
    else
      python3 -c '
import sys, zipfile, os
zpath, outdir = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(zpath) as zf:
    for m in zf.infolist():
        if m.is_dir(): continue
        target = os.path.join(outdir, os.path.basename(m.filename))
        with zf.open(m) as src, open(target, "wb") as dst:
            dst.write(src.read())
' "$src_file" "$tmp_dir"
    fi
    rm -f "$src_file"
  else
    mv "$src_file" "$tmp_dir/$(basename "$src_file")"
  fi

  local b
  for b in "$tmp_dir"/*.bundle; do
    [ -e "$b" ] || continue
    local bname sha
    bname="$(basename "$b")"
    sha="$(hash_file "$b")"
    if is_applied "$sha"; then
      echo "[$label] Skipping already-applied bundle: $bname (${sha:0:12})"
      mv -f "$b" "$dest_dir/applied/$bname"
    else
      local target="$dest_dir/$bname"
      if [ -f "$target" ] && [ "$(hash_file "$target")" != "$sha" ]; then
        target="$dest_dir/${bname%.bundle}-${sha:0:8}.bundle"
      fi
      mv -f "$b" "$target"
      echo "[$label] Queued new bundle: $(basename "$target") (${sha:0:12})"
    fi
  done

  rm -rf "$tmp_dir"
}

if [ ! -d "$DOWNLOADS_DIR" ]; then
  echo "Downloads directory not found: $DOWNLOADS_DIR" >&2
  exit 1
fi

shopt -s nullglob nocaseglob
found=0

# 1. Match lab bundles FIRST so they never fall into the main repo glob
for f in "$DOWNLOADS_DIR"/voucha-lab*.bundle "$DOWNLOADS_DIR"/voucha-lab*.bundle*.zip; do
  [ -f "$f" ] || continue
  echo "[lab] Fetching $(basename "$f")"
  unpack_and_dedupe "$f" "$LAB_BUNDLES" "lab"
  found=$((found + 1))
done

# 2. Match main code repo bundles (excluding lab bundles)
for f in "$DOWNLOADS_DIR"/voucha-*.bundle "$DOWNLOADS_DIR"/voucha-*.bundle*.zip "$DOWNLOADS_DIR"/voucha.bundle "$DOWNLOADS_DIR"/voucha.bundle*.zip; do
  [ -f "$f" ] || continue
  base="$(basename "$f")"
  [[ "${base,,}" == voucha-lab* ]] && continue
  echo "[voucha] Fetching $base"
  unpack_and_dedupe "$f" "$VOUCHA_BUNDLES" "voucha"
  found=$((found + 1))
done

shopt -u nullglob nocaseglob

if [ "$found" -eq 0 ]; then
  echo "No voucha bundles found in $DOWNLOADS_DIR."
fi

echo ""
echo "Pending bundles:"
echo "  voucha-lab: $(ls -1 "$LAB_BUNDLES"/*.bundle 2>/dev/null | xargs -r -n1 basename | tr '\n' ' ' || echo '(none)')"
echo "  voucha:     $(ls -1 "$VOUCHA_BUNDLES"/*.bundle 2>/dev/null | xargs -r -n1 basename | tr '\n' ' ' || echo '(none)')"
```

---

## 4. Full Script 2: `apply-voucha-bundles.sh`

All PR worktrees are created **inside `$LAB_DIR/worktrees/`** (never outside the lab). Includes SHA-256 state tracking, interactive multi-bundle picker, traceable PR bodies from commit history, 5-second CI polling up to 5 minutes (`300s`), safe worktree cleanup before `gh pr merge`, and auto-merge to `main` on CI pass.

```bash
#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="${LAB_DIR:-$HOME/Projects/voucha-lab}"
VOUCHA_DIR="${VOUCHA_DIR:-$HOME/Projects/voucha-lab/voucha}"
WORKTREE_ROOT="${WORKTREE_ROOT:-$LAB_DIR/worktrees}"
STATE_FILE="${STATE_FILE:-$HOME/.voucha-applied-bundles.tsv}"

LAB_BUNDLES="$LAB_DIR/bundles"
VOUCHA_BUNDLES="$VOUCHA_DIR/bundles"

mkdir -p "$LAB_BUNDLES/applied" "$VOUCHA_BUNDLES/applied" "$WORKTREE_ROOT"
touch "$STATE_FILE"

hash_file() {
  sha256sum "$1" | awk '{print $1}'
}

is_applied() {
  local sha="$1"
  awk -F'\t' -v h="$sha" '$1 == h { found=1 } END { exit !found }' "$STATE_FILE"
}

record_applied() {
  local sha="$1"
  local repo="$2"
  local filename="$3"
  local head_ref="$4"
  local ts
  ts="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
  printf '%s\t%s\t%s\t%s\t%s\n' "$sha" "$repo" "$filename" "$head_ref" "$ts" >> "$STATE_FILE"
}

wait_and_watch_pr_checks() {
  local branch="$1"
  local max_wait="${CI_WAIT_SEC:-300}"
  local elapsed=0
  echo "[voucha] Waiting for GitHub Actions checks to register on $branch (up to ${max_wait}s)..."
  while [ "$elapsed" -lt "$max_wait" ]; do
    local count
    count="$(gh pr view "$branch" --json statusCheckRollup --jq '.statusCheckRollup | length' 2>/dev/null || echo 0)"
    if [ "${count:-0}" -gt 0 ]; then
      echo "[voucha] Found $count check(s). Watching until completion..."
      gh pr checks "$branch" --watch --interval 5
      return $?
    fi
    sleep 5
    elapsed=$((elapsed + 5))
  done
  echo "[voucha] No checks appeared within ${max_wait}s. Re-run: gh pr checks $branch --watch"
  return 1
}

wait_and_watch_main_run() {
  local max_wait="${CI_WAIT_SEC:-300}"
  local elapsed=0
  local run_id=""
  echo "[voucha] Waiting for GitHub Actions workflow run on main (up to ${max_wait}s)..."
  while [ "$elapsed" -lt "$max_wait" ]; do
    run_id="$(gh run list --branch main --limit 1 --json databaseId --jq '.[0].databaseId' 2>/dev/null || true)"
    if [ -n "$run_id" ]; then
      gh run watch "$run_id" --exit-status
      return $?
    fi
    sleep 5
    elapsed=$((elapsed + 5))
  done
  echo "[voucha] No workflow run detected within ${max_wait}s; check GitHub Actions tab."
  return 0
}

archive_bundle() {
  local bundle="$1"
  local applied_dir
  applied_dir="$(dirname "$bundle")/applied"
  mkdir -p "$applied_dir"
  mv -f "$bundle" "$applied_dir/$(basename "$bundle")"
}

# Collects unapplied bundles (newest first), auto-skipping any already in STATE_FILE.
# Pauses and asks which bundle to apply whenever >1 pending bundle exists for a repo.
SELECTED_BUNDLE=""
select_pending_bundle() {
  local repo_label="$1"
  local bundle_dir="$2"
  SELECTED_BUNDLE=""

  local -a pending=()
  local f sha
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    sha="$(hash_file "$f")"
    if is_applied "$sha"; then
      echo "[$repo_label] Skipping already-applied bundle: $(basename "$f") (${sha:0:12})"
      archive_bundle "$f"
    else
      pending+=("$f")
    fi
  done < <(ls -1t "$bundle_dir"/*.bundle 2>/dev/null || true)

  local count="${#pending[@]}"
  if [ "$count" -eq 0 ]; then
    echo "=== [$repo_label] No new unapplied bundles in $bundle_dir ==="
    return 0
  elif [ "$count" -eq 1 ]; then
    SELECTED_BUNDLE="${pending[0]}"
    return 0
  fi

  echo ""
  echo "=== [$repo_label] Found $count unapplied bundles ==="
  local i=1 ref mtime size
  for f in "${pending[@]}"; do
    ref="$(git bundle list-heads "$f" 2>/dev/null | awk '{print $2}' | head -n 1 || echo "unknown")"
    mtime="$(date -r "$f" "+%Y-%m-%d %H:%M")"
    size="$(du -h "$f" | awk '{print $1}')"
    printf "  [%d] %s  (ref: %s | %s | %s)\n" "$i" "$(basename "$f")" "$ref" "$size" "$mtime"
    i=$((i + 1))
  done
  echo "  [s] Skip $repo_label for now"

  local choice
  while true; do
    read -r -p "Select bundle to apply for $repo_label [1-$count or s]: " choice
    if [[ "${choice,,}" == "s" ]]; then
      echo "[$repo_label] Skipped by user."
      SELECTED_BUNDLE=""
      return 0
    elif [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "$count" ]; then
      SELECTED_BUNDLE="${pending[$((choice - 1))]}"
      return 0
    else
      echo "Invalid selection. Enter a number from 1 to $count, or 's' to skip."
    fi
  done
}

# ==========================================
# 1. Apply voucha-lab bundle & push to main
# ==========================================
select_pending_bundle "voucha-lab" "$LAB_BUNDLES"
LAB_BUNDLE="$SELECTED_BUNDLE"
if [ -n "$LAB_BUNDLE" ]; then
  LAB_SHA="$(hash_file "$LAB_BUNDLE")"
  LAB_NAME="$(basename "$LAB_BUNDLE")"
  echo "=== [voucha-lab] Applying $LAB_NAME (${LAB_SHA:0:12}) ==="
  cd "$LAB_DIR"
  git checkout main
  git pull --ff-only origin main

  HEAD_REF="$(git bundle list-heads "$LAB_BUNDLE" | awk '{print $2}' | head -n 1)"
  BRANCH="${HEAD_REF#refs/heads/}"
  echo "[voucha-lab] Bundle ref: $HEAD_REF (branch: $BRANCH)"

  git fetch "$LAB_BUNDLE" "$HEAD_REF:refs/heads/$BRANCH" --force
  if [ "$BRANCH" != "main" ]; then
    git merge --no-edit "$BRANCH"
    git branch -d "$BRANCH" || true
  fi
  git push origin main

  record_applied "$LAB_SHA" "voucha-lab" "$LAB_NAME" "$HEAD_REF"
  archive_bundle "$LAB_BUNDLE"
  echo "[voucha-lab] Pushed to origin/main, recorded in state, and archived bundle."
fi

# ==============================================================================
# 2. Apply voucha bundle in $LAB_DIR/worktrees, open PR, watch CI & auto-merge
# ==============================================================================
select_pending_bundle "voucha" "$VOUCHA_BUNDLES"
VOUCHA_BUNDLE="$SELECTED_BUNDLE"
if [ -n "$VOUCHA_BUNDLE" ]; then
  VOUCHA_SHA="$(hash_file "$VOUCHA_BUNDLE")"
  VOUCHA_NAME="$(basename "$VOUCHA_BUNDLE")"
  echo "=== [voucha] Applying $VOUCHA_NAME (${VOUCHA_SHA:0:12}) ==="
  cd "$VOUCHA_DIR"

  HEAD_REF="$(git bundle list-heads "$VOUCHA_BUNDLE" | awk '{print $2}' | head -n 1)"
  BRANCH="${HEAD_REF#refs/heads/}"
  echo "[voucha] Bundle ref: $HEAD_REF (branch: $BRANCH)"

  if ! git ls-remote --exit-code --heads origin main >/dev/null 2>&1; then
    echo "[voucha] Remote main does not exist yet — bootstrapping initial main branch..."
    git fetch "$VOUCHA_BUNDLE" "$HEAD_REF:refs/heads/main"
    git checkout main
    git push -u origin main

    record_applied "$VOUCHA_SHA" "voucha" "$VOUCHA_NAME" "$HEAD_REF"
    archive_bundle "$VOUCHA_BUNDLE"
    echo "[voucha] Bootstrapped origin/main and recorded in state."
    wait_and_watch_main_run
  else
    git fetch origin main
    git checkout main
    git reset --hard origin/main

    if [ "$BRANCH" = "main" ]; then
      BRANCH="bundle/${VOUCHA_NAME%.bundle}"
    fi

    git fetch "$VOUCHA_BUNDLE" "$HEAD_REF:refs/heads/$BRANCH" --force

    SAFE_NAME="${BRANCH//\//-}"
    WT_PATH="$WORKTREE_ROOT/$SAFE_NAME"
    mkdir -p "$WORKTREE_ROOT"

    if [ -d "$WT_PATH" ]; then
      git worktree remove --force "$WT_PATH"
    fi
    git worktree add "$WT_PATH" "$BRANCH"

    cd "$WT_PATH"
    git push -u origin "$BRANCH" --force-with-lease

    PR_TITLE="$(git log -1 --pretty=%s)"
    PR_BODY="$(git log origin/main..HEAD --stat --format='### %s%n%n%b')"
    if [ -z "$PR_BODY" ]; then
      PR_BODY="Automated bundle PR for branch \`$BRANCH\`."
    fi

    if ! gh pr view "$BRANCH" >/dev/null 2>&1; then
      gh pr create --base main --head "$BRANCH" --title "$PR_TITLE" --body "$PR_BODY"
    else
      echo "[voucha] Updating existing PR description for $BRANCH"
      gh pr edit "$BRANCH" --title "$PR_TITLE" --body "$PR_BODY"
    fi

    record_applied "$VOUCHA_SHA" "voucha" "$VOUCHA_NAME" "$HEAD_REF"
    archive_bundle "$VOUCHA_BUNDLE"
    echo "[voucha] Recorded in state and archived bundle."

    if wait_and_watch_pr_checks "$BRANCH"; then
      echo "[voucha] CI passed! Auto-merging PR ($BRANCH) into main..."
      cd "$VOUCHA_DIR"
      git worktree remove --force "$WT_PATH" 2>/dev/null || true
      gh pr merge "$BRANCH" --merge --delete-branch
      git fetch origin main
      git checkout main
      git reset --hard origin/main
      echo "[voucha] Merged to main and synced local repo."
    else
      echo "[voucha] CI did not pass; PR left open for inspection." >&2
      exit 1
    fi
  fi
fi
```

---

## 5. One-Time Setup & Known Pitfalls Avoided

```bash
mkdir -p ~/bin
# Save both scripts into ~/bin/ and make executable:
chmod +x ~/bin/fetch-voucha-bundles.sh ~/bin/apply-voucha-bundles.sh
export PATH="$HOME/bin:$PATH"   # persist in ~/.bashrc
```

### Pitfalls Already Solved in These Scripts
- **`nullglob` literal filename bug:** Both download loops include `[ -f "$f" ] || continue` so non-wildcard fallback names never trigger `mv: cannot stat`.
- **Worktree clutter:** All worktrees live inside `$LAB_DIR/worktrees/` (excluded from lab git status via `.git/info/exclude`), keeping `~/Projects` clean.
- **GitHub Actions registration lag:** `wait_and_watch_pr_checks` polls `statusCheckRollup | length` every 5 seconds for up to 5 minutes (`300s`) before calling `gh pr checks --watch`.
- **`gh pr merge --delete-branch` worktree lock:** The script removes `$WT_PATH` and `cd`s back into `$VOUCHA_DIR` **before** calling `gh pr merge`, avoiding `fatal: 'main' is already used by worktree`.
- **Diverged local `main`:** Syncs via `git fetch origin main && git checkout main && git reset --hard origin/main` since `origin/main` is canonical after GitHub PR merges.
