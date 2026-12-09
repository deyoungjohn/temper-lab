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
- **Active Phase:** Phase 2 — Static Pine Risk Linter, OpenPineScript Engine & Terminal Chart UI (Complete; ready for Phase 3)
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
- **BD-006 (Browser-Safe Core Subpaths):** `@temper/core/linter` and `@temper/core/pine` are zero-Node-builtin subpath exports so Next.js 15 client components and Browser Web Workers can run Pine linting and OpenPineScript replay without bundling `node:fs` from `fixtures.ts`.
- **BD-005 (Strict Server-Side API Key & Attribution):** `CG_PRO_API_KEY` stays server-only (never `NEXT_PUBLIC_*`); every chart, table, and Passport displays `"Data by CoinGecko API"`.

---

## Chronological Change Log

### 2026-12-08 — Phase 0: Workspace Setup & Bootstrap
- Cloned `deyoungjohn/temper-lab` (base commit `d86334ec555185ab43e7a0c9a72d1ec49cb83d06` containing `temper_product_blueprint.md`) and empty `deyoungjohn/temper`.
- Created core governance and planning docs in `temper-lab`: `AGENTS.md`, `BUILD_PLAN.md`, `MEMORY.md`, `FRICTION_LOG.md`, `ORCHESTRATOR.md`, `Cloud-Mode.md`, plus `handoffs/`, `prompts/`, and customized WSL Cloud-Mode scripts (`scripts/fetch-temper-bundles.sh`, `scripts/apply-temper-bundles.sh`).
- Bootstrapped `temper` `main` with initial root `package.json` (`clean`, `build`, `typecheck`, `test`), `.gitignore`, `.env.example`, `.github/workflows/ci.yml`, and `README.md`.
- Verified local quality gate in `temper` and exported verified `.bundle.zip` archives for both repos.

### 2026-12-09 — Phase 1: Monorepo App, CoinGecko Data Layer & Verified Fixtures
- Synced both `temper-lab` and `temper` with `origin/main` via `git pull --ff-only origin main`.
- Created npm workspace monorepo in `temper` (`@temper/core`, `@temper/web`, `@temper/worker`) on branch `feat/phase1-coingecko-data-layer` with `tsconfig.base.json` and `drizzle.config.ts`.
- Implemented `@temper/core`:
  - Server-only `CoinGeckoClient` (strict browser guard, `/liquidity_events` hard block, Analyst Plan TTL caching, automatic fixture fallback when `CG_PRO_API_KEY` is unset).
  - Verified xStocks registry (8 primary + 2 secondary Raydium CLMM pools) with hard exclusion of Ondo `*on` tokens.
  - Cross-venue basis (`computeBasisBps`) and UTC market regime classifier (`US_MARKET_HOURS`, `EXTENDED_HOURS`, `WEEKEND_CLOSED`).
  - Upstash Redis cache wrapper with in-memory TTL fallback + Drizzle ORM Postgres schema (`strategies`, `gate_passes`, `passports`, `trades`, `blocked_trades`, `shadow_calibrations`, `fixtures`).
- Added deterministic `/fixtures/` (`xstocks-pools.json`, `nvdax-ohlcv-1h.json`, `crclx-ohlcv-1h.json`, `nvdax-trades.json`, `nvdax-basis.json`).
- Built `@temper/web` (Next.js 15 App Router UI + `/api/pools`, `/api/pools/[address]/ohlcv`, `/api/pools/[address]/basis`, `/api/health/coingecko`) and `@temper/worker` skeleton.
- Verified `npm run clean && npm run build && npm run typecheck && npm test` (2/2 root tests, 6/6 `@temper/core` tests) and confirmed zero `CG_PRO_API_KEY` references in `apps/web/.next/static/`.

### 2026-12-09 — Phase 2: Static Pine Risk Linter, OpenPineScript Engine & Terminal Chart UI
- Synced both `temper-lab` and `temper` with `origin/main` via `git pull --ff-only origin main`.
- Implemented Module 1 Static Pine Script Risk Linter (`packages/core/src/linter/`) on branch `feat/phase2-pine-engine-and-charts`:
  - `LOOKAHEAD_BIAS` (`ERROR` — blocks live gate), `REPAINTING_SECURITY` (`WARN`), `INTRABAR_MISMATCH` (`WARN`), and `UNBOUNDED_RISK` (`WARN`).
- Implemented OpenPineScript v1–v6 execution wrapper (`packages/core/src/pine/`) with `openpinescript@0.2.2`, UTC chart settings, and 3 presets (`nasdaq-ema-naive`, `us-session-guarded`, `lookahead-trap`).
- Built Temper Terminal UI (`apps/web`):
  - Off-thread Browser Web Worker (`src/workers/pine.worker.ts`) for instant Pine linting and backtest replay.
  - Line-numbered Pine editor with `ERROR`/`WARN` line highlights and diagnostics panel (`src/components/PineTerminal.tsx`).
  - TradingView Lightweight Charts v5 (`lightweight-charts@5.3.0`) candlestick view with Pine indicator overlays, buy/sell execution markers, shaded UTC weekend/extended-hours regimes, synchronized Basis Spread (bps) sub-pane, and `"Data by CoinGecko API"` attribution (`src/components/TemperChart.tsx`).
- Verified `npm run clean && npm run build && npm run typecheck && npm test` (2/2 root tests, 11/11 `@temper/core` tests) and zero `CG_PRO_API_KEY` references in `apps/web/.next/static/`.
