# AGENTS.md — Hard Rules for All Temper Agents

These rules are non-negotiable for every agent operating on **Temper** (`temper-lab` and `temper`). Violating any rule here is a hard stop.

---

## Rule 0 — Sync Before Any Work (Mandatory)
- Before reading, editing, branching, shipping, or updating anything, ALWAYS run `git pull --ff-only origin main` on **both** `temper-lab` and `temper`.
- Never build on stale local `main` or assume the workspace matches `origin/main`.

## Rule 1 — Main Branch Authority
- **Only the Orchestrator can push to `main`.**
- All other agents MUST branch off `main` (e.g., `feat/<phase-name>`, `fix/<issue>`, `chore/<task>`), push to their branch, and open a Pull Request to be reviewed and merged by the Orchestrator.
- Default branch on both repos is `main`. `master` is disallowed and must never be created.
- All code changes enter `temper` (`main`) exclusively via feature branches + PRs + passing GitHub Actions CI (except the initial empty-repo bootstrap).

## Rule 2 — Strict Two-Repository Boundary
- **`temper-lab` (Private / Internal Lab Repo):** Houses `AGENTS.md`, `BUILD_PLAN.md`, `ORCHESTRATOR.md`, `MEMORY.md`, `FRICTION_LOG.md`, `Cloud-Mode.md`, `temper_product_blueprint.md`, `handoffs/`, `prompts/`, and `scripts/`.
- **`temper` (Public Code Repo):** Houses production application code, tests, committed `/fixtures/`, `.env.example`, `.github/workflows/ci.yml`, and public `README.md` ONLY.
- **Never** commit internal lab docs, handoffs, agent prompts, memory logs, bundles, or secrets into `temper`.

## Rule 3 — Cloud-Mode Build & Shipping Workflow
- Follow `Cloud-Mode.md` for every delivery from the cloud sandbox to WSL:
  1. `git pull --ff-only origin main` on both repos.
  2. Branch off `main` in `temper` (`feat/<phase-name>`) and implement code + unit/integration tests.
  3. Run the full local quality gate before committing:
     ```bash
     npm run clean && npm run build && npm run typecheck && npm test
     ```
  4. Commit `temper` with a structured multi-line commit message containing `## Summary`, `## Key Changes`, and `## Verification` so PR bodies auto-populate cleanly.
  5. Update `temper-lab` (`MEMORY.md`, `FRICTION_LOG.md`, `ORCHESTRATOR.md`, `BUILD_PLAN.md`) on a branch (`chore/<phase>-memory-update`) and commit.
  6. Export and verify incremental git bundles (`git bundle create` + `git bundle verify`) and wrap each `.bundle` in a `.bundle.zip` archive. (For an empty brand-new repo with 0 commits on `origin`, export `main` directly.)
- **Worktrees Inside Lab Only:** All temporary PR worktrees MUST live under `$LAB_DIR/worktrees/<branch>` — never outside `~/Projects/temper-lab`.
- **Zero Untracked Noise:** Exclude `bundles/`, `worktrees/`, and the nested `temper/` folder locally via `.git/info/exclude` (never dirty tracked `.gitignore` files with local tooling folders).

## Rule 4 — Security, Keys & Hackathon Disqualification Guards
- **Zero Committed Secrets:** Never commit API keys, wallet private keys, RPC keys, or `.env` files. Only `.env.example` with empty placeholder values may be committed.
- **Server-Side CoinGecko Key Only:** `CG_PRO_API_KEY` MUST remain strictly server-side (never `NEXT_PUBLIC_*`, never sent to the browser).
- **Mandatory Attribution:** Display **"Data by CoinGecko API"** visibly on every chart, data table, terminal view, and Strategy Passport.
- **Zero Fabricated Data:** Every backtest metric, CLMM quote, live swap, and Solscan Memo receipt MUST be reproducible from live CoinGecko / Jupiter APIs or committed `/fixtures/` JSONs. Never hardcode fake profits or fake transaction hashes.
- **Single-Track Focus:** Temper is entered **only** in the **Trading & Financial Markets with CoinGecko Data** track (Superteam Earn × CoinGecko API, Long Tail Hackathon, Dec 1–15, 2026).

## Rule 5 — Hard CoinGecko & Solana API Constraints
- **Default Universe = Backed/Kraken `xStocks` (`*x / USDC` and `MSTRx / SOL` on Raydium CLMM).**
- **Exclude Ondo tokenized stocks (`*on`)** from AMM OHLCV and pool discovery (they rely on brokerage mint/redeem and have near-zero Solana AMM liquidity/volume).
- **Never call `/liquidity_events`** on Raydium CLMM or Orca pools (CoinGecko's `/liquidity_events` supports only PumpSwap and Meteora DAMM v2 and returns HTTP 400 on Raydium CLMM).
- **Protect CoinGecko Credit Budget:** Cache REST endpoints in Redis (`60s` OHLCV/trades, `30s` pool/basis, `15m` pool search), subscribe WebSockets (`G1`/`G2`) only to active deployed pools, and poll `/key` every 10 minutes.
- **No Custom Anchor Program:** Mainnet execution uses `@solana/wallet-adapter`, a dedicated policy-bounded execution wallet, Jupiter Swap & Quote API, Solana Actions/Blinks, and the Solana Memo Program.

## Rule 6 — Permanent Memory & Friction Discipline
- Every completed phase, architectural decision, bug fix, or shipping event MUST be logged in `MEMORY.md`.
- Every bug, wrong assumption, API quirk, or environment snag MUST be logged in `FRICTION_LOG.md` with its root cause and verified fix.
- Never silently drop a failing test, skip typechecking, or leave broken state across phases.

---

## Current Agent Roster
- **Active Agent:** Single agent (acting as both Orchestrator and Builder until additional specialized agents are added).
- **Human Operator (WSL):** Runs `fetch-temper-bundles.sh && apply-temper-bundles.sh` to apply bundles, open PRs, watch GitHub Actions CI, and merge to `main`.
