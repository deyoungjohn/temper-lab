# MEMORY.md — Temper Permanent Agent Memory & Build Log

This file is the permanent, append-only institutional memory for all agents working on **Temper**. Always read this file and `AGENTS.md` after `git pull` before starting any task.

---

## Permanent Operational Rules (Never Forget)
1. **Git Pull First (Always):** ALWAYS run `git pull --ff-only origin main` on both `temper-lab` and `temper` before shipping, editing, branching, or updating anything.
2. **Cloud-Mode Workflow:** Follow `Cloud-Mode.md` strictly — build and test in the cloud sandbox, export verified incremental git bundles wrapped in `.bundle.zip`, and ship into WSL via `fetch-temper-bundles.sh && apply-temper-bundles.sh`.
3. **Orchestrator-Only Main:** Only the Orchestrator pushes to `main`. All other agents push to feature branches and open PRs for Orchestrator review and merge. (Currently: 1 active agent acting as Orchestrator + Builder.)
4. **Canonical WSL Paths:**
   - Windows Downloads: `/mnt/c/users/dell/downloads`
   - Lab Repo (`temper-lab`): `~/Projects/temper-lab`
   - Code Repo (`temper`): `~/Projects/temper-lab/temper`
   - Applied Bundles State File: `~/.temper-applied-bundles.tsv`
5. **Repo Split:**
   - `deyoungjohn/temper-lab` — Private/internal docs (`AGENTS.md`, `BUILD_PLAN.md`, `MEMORY.md`, `FRICTION_LOG.md`, `ORCHESTRATOR.md`, `Cloud-Mode.md`, `temper_product_blueprint.md`, `handoffs/`, `prompts/`, `scripts/`).
   - `deyoungjohn/temper` — Public production code repo (Next.js 15 + worker + core engine + tests + `/fixtures/` + CI).

---

## Current Project State
- **Active Phase:** Phase 0 — Workspace Setup & Repo Bootstrap (Complete; ready for Phase 1)
- **Target Hackathon:** Long Tail: a CoinGecko API Hackathon on Solana (*Trading & Financial Markets with CoinGecko Data* — 100% single-track focus)
- **Build Window:** Dec 9 – Dec 15, 2026 (Closes Dec 15, 23:59 UTC)
- **API Plan:** CoinGecko Analyst Plan (500k monthly calls, 500 RPM, 10 WS, 100 subs/channel)
- **Verified Primary xStocks Universe (Raydium CLMM):** `NVDAx/USDC`, `CRCLx/USDC`, `TSLAx/USDC`, `QQQx/USDC`, `SPYx/USDC`, `METAx/USDC`, `COINx/USDC`, `MSTRx/SOL` (secondary: `AMZNx/USDC`, `AAPLx/USDC`).

---

## Crucial Build Decisions
- **BD-001 (Zero Custom Anchor Program):** Use `@solana/wallet-adapter`, scoped policy-bounded execution wallet, Jupiter Swap & Quote API, Solana Actions/Blinks, and Solana Memo Program for mainnet receipts. Keeps 7-day sprint focused on trading math, risk gates, and reliability.
- **BD-002 (Unified Pine Runtime):** Use OpenPineScript so identical transpiled JS runs in both Browser Web Worker (instant replay) and Node.js 24/7 worker (live bar evaluation).
- **BD-003 (Exclude Ondo `*on` & `/liquidity_events`):** Ondo tokenized stocks have near-zero Solana AMM liquidity; CoinGecko `/liquidity_events` returns HTTP 400 on Raydium CLMM. Hard-filter Ondo `*on` and use Jupiter Quote Ladder + CoinGecko OHLCV/trades instead.
- **BD-004 (Dual-Window Pre-Flight Gate + Shadow Calibration):** Enforce 70% Dev / 30% Unseen Holdout with SHA-256 locked `thresholds_fingerprint` and 24h TTL `GATE_PASS` bound to `.pine` SHA-256. Mirror live swaps in Shadow Mode for 3-way `bps` divergence calibration.
- **BD-005 (Strict Server-Side API Key & Attribution):** `CG_PRO_API_KEY` stays server-only (never `NEXT_PUBLIC_*`); every chart, table, and Passport displays `"Data by CoinGecko API"`.

---

## Chronological Change Log

### 2026-12-08 — Phase 0: Workspace Setup & Bootstrap
- Cloned `deyoungjohn/temper-lab` (base commit `d86334ec555185ab43e7a0c9a72d1ec49cb83d06` containing `temper_product_blueprint.md`) and empty `deyoungjohn/temper`.
- Created core governance and planning docs in `temper-lab`: `AGENTS.md`, `BUILD_PLAN.md`, `MEMORY.md`, `FRICTION_LOG.md`, `ORCHESTRATOR.md`, `Cloud-Mode.md`, plus `handoffs/`, `prompts/`, and customized WSL Cloud-Mode scripts (`scripts/fetch-temper-bundles.sh`, `scripts/apply-temper-bundles.sh`).
- Bootstrapped `temper` `main` with initial root `package.json` (`clean`, `build`, `typecheck`, `test`), `.gitignore`, `.env.example`, `.github/workflows/ci.yml`, and `README.md`.
- Verified local quality gate in `temper` and exported verified `.bundle.zip` archives for both repos.
