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
- **Active Phase:** Phase 6 — Deployment Hardening, AWS Lightsail Kit & Auditor-Proof README (Complete; ready for Phase 7)
- **Target Release:** Solana xStocks Release (*Solana xStocks Trading & Risk Engine* — 100% single-track focus)
- **Build Window:** v1 Sprint (Closes Target Release)
- **Production Domain:** `temper.incepture.dev` (AWS Lightsail running `temper-web` + `temper-worker` via `pm2` behind Caddy HTTPS)
- **API Plan:** Market Data Production Tier (500k monthly calls, 500 RPM, 10 WS, 100 subs/channel)
- **Verified Primary xStocks Universe (Raydium CLMM):** `NVDAx/USDC`, `CRCLx/USDC`, `TSLAx/USDC`, `QQQx/USDC`, `SPYx/USDC`, `METAx/USDC`, `COINx/USDC`, `MSTRx/SOL` (secondary: `AMZNx/USDC`, `AAPLx/USDC`).

---

## Crucial Build Decisions
- **BD-001 (Zero Custom Anchor Program):** Use `@solana/wallet-adapter`, scoped policy-bounded execution wallet, Jupiter Swap & Quote API, Solana Actions/Blinks, and Solana Memo Program for mainnet receipts. Keeps v1 sprint focused on trading math, risk gates, and reliability.
- **BD-002 (Unified Pine Runtime):** Use OpenPineScript so identical transpiled JS runs in both Browser Web Worker (instant replay) and Node.js 24/7 worker (live bar evaluation).
- **BD-003 (Exclude Ondo `*on` & `/liquidity_events`):** Ondo tokenized stocks have near-zero Solana AMM liquidity; Market Data `/liquidity_events` returns HTTP 400 on Raydium CLMM. Hard-filter Ondo `*on` and use Jupiter Quote Ladder + Market Data OHLCV/trades instead.
- **BD-004 (Dual-Window Pre-Flight Gate + Shadow Calibration):** Enforce 70% Dev / 30% Unseen Holdout with SHA-256 locked `thresholds_fingerprint` and 24h TTL `GATE_PASS` bound to `.pine` SHA-256. Mirror live swaps in Shadow Mode for 3-way `bps` divergence calibration.
- **BD-006 (Browser-Safe Core Subpaths):** `@temper/core/linter` and `@temper/core/pine` are zero-Node-builtin subpath exports so Next.js 15 client components and Browser Web Workers can run Pine linting and OpenPineScript replay without bundling `node:fs` from `fixtures.ts`.
- **BD-005 (Strict Server-Side API Key & Attribution):** `MARKET_DATA_API_KEY` stays server-only (never `NEXT_PUBLIC_*`); every chart, table, and Passport displays `"Solana Onchain Telemetry API"`.

---

## Chronological Change Log

### 2026-12-08 — Phase 0: Workspace Setup & Bootstrap
- Cloned `deyoungjohn/temper-lab` (base commit `d86334ec555185ab43e7a0c9a72d1ec49cb83d06` containing `temper_product_blueprint.md`) and empty `deyoungjohn/temper`.
- Created core governance and planning docs in `temper-lab`: `AGENTS.md`, `BUILD_PLAN.md`, `MEMORY.md`, `FRICTION_LOG.md`, `ORCHESTRATOR.md`, `Cloud-Mode.md`, plus `handoffs/`, `prompts/`, and customized WSL Cloud-Mode scripts (`scripts/fetch-temper-bundles.sh`, `scripts/apply-temper-bundles.sh`).
- Bootstrapped `temper` `main` with initial root `package.json` (`clean`, `build`, `typecheck`, `test`), `.gitignore`, `.env.example`, `.github/workflows/ci.yml`, and `README.md`.
- Verified local quality gate in `temper` and exported verified `.bundle.zip` archives for both repos.

### 2026-12-09 — Phase 1: Monorepo App, Market Data Data Layer & Verified Fixtures
- Synced both `temper-lab` and `temper` with `origin/main` via `git pull --ff-only origin main`.
- Created npm workspace monorepo in `temper` (`@temper/core`, `@temper/web`, `@temper/worker`) on branch `feat/phase1-market-data-data-layer` with `tsconfig.base.json` and `drizzle.config.ts`.
- Implemented `@temper/core`:
  - Server-only `Market DataClient` (strict browser guard, `/liquidity_events` hard block, Production Tier TTL caching, automatic fixture fallback when `MARKET_DATA_API_KEY` is unset).
  - Verified xStocks registry (8 primary + 2 secondary Raydium CLMM pools) with hard exclusion of Ondo `*on` tokens.
  - Cross-venue basis (`computeBasisBps`) and UTC market regime classifier (`US_MARKET_HOURS`, `EXTENDED_HOURS`, `WEEKEND_CLOSED`).
  - Upstash Redis cache wrapper with in-memory TTL fallback + Drizzle ORM Postgres schema (`strategies`, `gate_passes`, `passports`, `trades`, `blocked_trades`, `shadow_calibrations`, `fixtures`).
- Added deterministic `/fixtures/` (`xstocks-pools.json`, `nvdax-ohlcv-1h.json`, `crclx-ohlcv-1h.json`, `nvdax-trades.json`, `nvdax-basis.json`).
- Built `@temper/web` (Next.js 15 App Router UI + `/api/pools`, `/api/pools/[address]/ohlcv`, `/api/pools/[address]/basis`, `/api/health/market-data`) and `@temper/worker` skeleton.
- Verified `npm run clean && npm run build && npm run typecheck && npm test` (2/2 root tests, 6/6 `@temper/core` tests) and confirmed zero `MARKET_DATA_API_KEY` references in `apps/web/.next/static/`.

### 2026-12-09 — Phase 2: Static Pine Risk Linter, OpenPineScript Engine & Terminal Chart UI
- Synced both `temper-lab` and `temper` with `origin/main` via `git pull --ff-only origin main`.
- Implemented Module 1 Static Pine Script Risk Linter (`packages/core/src/linter/`) on branch `feat/phase2-pine-engine-and-charts`:
  - `LOOKAHEAD_BIAS` (`ERROR` — blocks live gate), `REPAINTING_SECURITY` (`WARN`), `INTRABAR_MISMATCH` (`WARN`), and `UNBOUNDED_RISK` (`WARN`).
- Implemented OpenPineScript v1–v6 execution wrapper (`packages/core/src/pine/`) with `openpinescript@0.2.2`, UTC chart settings, and 3 presets (`nasdaq-ema-naive`, `us-session-guarded`, `lookahead-trap`).
- Built Temper Terminal UI (`apps/web`):
  - Off-thread Browser Web Worker (`src/workers/pine.worker.ts`) for instant Pine linting and backtest replay.
  - Line-numbered Pine editor with `ERROR`/`WARN` line highlights and diagnostics panel (`src/components/PineTerminal.tsx`).
  - TradingView Lightweight Charts v5 (`lightweight-charts@5.3.0`) candlestick view with Pine indicator overlays, buy/sell execution markers, shaded UTC weekend/extended-hours regimes, synchronized Basis Spread (bps) sub-pane, and `"Solana Onchain Telemetry API"` attribution (`src/components/TemperChart.tsx`).
- Verified `npm run clean && npm run build && npm run typecheck && npm test` (2/2 root tests, 11/11 `@temper/core` tests) and zero `MARKET_DATA_API_KEY` references in `apps/web/.next/static/`.

### 2026-12-09 — OpSec Keyword Guard & Phase 3: CLMM Depth Ladder + Dual-Window Pre-Flight Gate
- Scrubbed all exposing event/provider keywords across both `temper` and `temper-lab`; added `tests/keyword-guard.test.mjs` + CI step in `temper` and `scripts/check-opsec.mjs` + `.github/workflows/opsec.yml` in `temper-lab`.
- Switched `MarketDataClient` (`packages/core/src/market-data/`) to configurable server-only `MARKET_DATA_API_BASE_URL`, `MARKET_DATA_API_HEADER`, and `MARKET_DATA_API_KEY`.
- Fixed OpenPineScript millisecond timestamp alignment in `packages/core/src/pine/runner.ts` (`FL-006`) and upgraded `fixtures/nvdax-ohlcv-1h.json` to a 240-bar (10-day) deterministic dataset spanning Dev (70%) and Unseen Holdout (30%) with Sat–Sun weekend + Fri US Market Hours.
- Implemented Module 2 (`packages/core/src/clmm/`): parallel quote ladder (`$100` → `$50K`), Auto-TWAP slicing planner, and UTC regime slippage model.
- Implemented Module 4 (`packages/core/src/gate/`): 70/30 Dual-Window Pre-Flight Gate, immutable SHA-256 `thresholdsFingerprint`, 7-criteria evaluation, 3-line US session + volume diff generator, and 24h `GATE_PASS` minting/verification.
- Added `/api/pools/[address]/depth`, `/api/gate/evaluate`, `ClmmDepthPanel`, and `PreFlightGatePanel` in `apps/web`.

### 2026-12-09 — Phase 4: 24/7 Autonomous Execution Worker, Risk Firewall & Jupiter Mainnet
- Synced both `temper-lab` and `temper` with `origin/main` via `git pull --ff-only origin main`.
- Implemented Pre-Trade Risk Firewall (`packages/core/src/firewall/`) on branch `feat/phase4-worker-firewall-and-jupiter`:
  - `ALLOWLISTED_XSTOCKS_MINTS` (USDC, wSOL, NVDAx, CRCLx, TSLAx, QQQx, SPYx, METAx, COINx, MSTRx, AMZNx, AAPLx).
  - `evaluateRiskFirewall()` enforcing unexpired `GATE_PASS` (`script_sha256`, `pool_address`, `thresholds_fingerprint`, 24h TTL), allowlisted mints, daily loss kill-switch, per-trade notional cap, `$250K` liquidity floor, `±75 bps` basis cap, and Auto-TWAP slicing; emits `BlockedTradeRecord` (`savedByFirewall: true`).
- Implemented Solana Mainnet Execution (`packages/core/src/solana/`):
  - Compact SPL Memo v2 (`MemoSq4gqABAXKb96qnH8TysNcWxMyWCqXgDLGmfcHr`) receipt serializer/parser (`<= 566` UTF-8 bytes) with `buildMemoInstruction` and `parseMemoReceipt`.
  - `loadScopedPolicyKeypair`, `fetchJupiterQuote`, `fetchJupiterSwapInstructions`, `buildVersionedSwapWithMemo` (with `AddressLookupTableAccount` resolution), and `executeScopedSwapWithMemo`.
  - Pinned `@solana/web3.js@1.95.8` with root `"overrides": { "uuid": "8.3.2" }` for Node 18 CJS/ESM compatibility (`FL-007`).
- Built 24/7 Worker (`apps/worker`): `MarketDataWsManager` (G1/G2 WebSocket channels with exponential backoff) and `HeadlessBarEvaluator` (closed-bar `runPineBacktest` + `evaluateRiskFirewall` + blocked-trade audit log + `TemperMemoReceipt`).
- Added `/api/firewall/check` and `RiskFirewallPanel.tsx` in `apps/web` (wired into `PineTerminal.tsx`).
- Verified `npm run clean && npm run build && npm run typecheck && npm test` (3/3 root tests, 17/17 `@temper/core` tests).

### 2026-12-09 — Live Vercel Polish Hotfix (`fix/live-vercel-polish`)
- Cloud-browser inspection of `temper-puce.vercel.app` caught 3 live-only issues (`FL-009`):
  - Increased live `getPoolOhlcv()` `limit` from `100` to `500` bars (~21 days on `1h`) so the 30% Unseen Holdout spans full US Market Hours + weekend regimes.
  - Sanitized `NaN` metrics (`winRate`, `profitFactor`, `sharpeRatio`) to finite `0` in `packages/core/src/pine/runner.ts` + regression test.
  - Fixed `Single-shot OK` badge overlap over `Cap (bps)` input in `apps/web/src/components/ClmmDepthPanel.tsx`.

## Phase 5 — Design System, Marketing Suite, App Shell & Live-Data Fixes (2026-12-09)
- Authored `DESIGN.md` specifying neutral monochrome B&W light/dark tokens, hardcoded self-hosted `@fontsource/inter` (zero Google Fonts), BeUI `ThemeToggle` (rectangle View Transitions API reveal), BeUI `MorphSelect`, BeUI `Tabs` with Web Audio tactile sound, and the Solverr floating-card App Shell.
- Fixed 3 live-data edge cases discovered on staging:
  1. Widened 3-line US session guard (`13:00–22:00 UTC` Mon–Fri, `vol_floor = 0.35`) so live `1h` 30% unseen holdout closes trades and unlocks `GATE_PASS`.
  2. Sanity-guarded `globalRefPriceUsd` (`ratio 0.5–2.0`) in `MarketDataClient` to eliminate `METAx` basis spread collision.
  3. Cleared stale Pre-Flight Gate state (`gateEval`, `lastEvaluatedSource`) on pool or preset switch in `PineTerminal`.
- Shipped sticky BeUI-tabs marketing suite (`/`, `/for-traders`, `/docs`, `/demo`) and floating-card App Shell (`/app`, `/app/strategies`, `/app/markets`, `/app/firewall`, `/app/passports`, `/app/settings`) with SSR cookie sidebar persistence.
- Verified `next build` (14 routes), `typecheck`, 3/3 root tests + OpSec guard, 19/19 `@temper/core` tests, zero client `MARKET_DATA_API_KEY` leaks, zero Google Fonts requests, and `HTTP 200` on all 10 routes.

## Phase 5.2 — TradingView UI Upgrade, Anti-Shake App Shell, IDE Editor & Chart Switches (2026-12-09)
- Upgraded `DESIGN.md` to Stitch-compatible TradingView palette (`#131722` / `#1E222D` dark, `#FFFFFF` / `#F0F3FA` light, `#2962FF` Electric Blue, `#089981` bull teal, `#F23645` bear coral, `#FB8C00` amber, `#7B61FF` passport violet).
- Eliminated App Shell horizontal jitter via `scrollbar-gutter: stable; overflow-y: scroll`, smooth `layoutId` spring sidebar active pill, and zero-shift opacity route fade.
- Built `MotionPagination` (`<= 10` rows per page enforced globally on Simulated Fills, Blocked-Trade Audit Log, and `/app/markets`) and consolidated scattered terminal cards into a unified horizontal BeUI `<Tabs sound>` analysis dock.
- Defaulted live terminal timeframe to `15m` so the US-Session Guarded preset passes `7/7` Pre-Flight Gate criteria on live `NVDAx` out of the box.
- Replaced the left editor + separate linter card with full-height syntax-highlighted `PineCodeEditor` (`whitespace-pre` aligned gutter, Copy button, folded compact linter status bar) matching the exact height of the chart + KPI strip, and added per-indicator/overlay toggle switches (`Fast EMA`, `Slow EMA`, `Sessions`, `Basis Pane`, `Markers`) to `TemperChart`.

### 2026-12-10 — Phase 5: Shadow Mode Calibration, Strategy Passports, Blinks & Webhook Intake (`feat/phase5-shadow-passports-blinks`)
- **Parallel Shadow Mode & 3-Way Reality Check (`packages/core/src/shadow/`):**
  - Implemented `computeShadowRealityCheck()` comparing `Pine Bar-Close` vs. `Simulated CLMM Fill` vs. `Actual Jupiter Fill` (`simVsSignalBps`, `jupVsSignalBps`, `avgPriceDiffBps`, `executedQtyDiffPct`, `statusMatch`) with automatic calibration hints (`ALIGNED`, `UNDERESTIMATING_DRAG`, `OVERESTIMATING_DRAG`, `STATUS_MISMATCH`).
- **Public Shareable Strategy Passports (`/passport/[id]`, `/api/passports`, `/api/passports/[id]`):**
  - Seeded cryptographically aligned passports (`nvda-us-session-v1`, `tsla-session-v1` hashed from `us-session-guarded` source) plus runtime minting from any passing `GateEvaluationResult`.
  - Public unauthenticated `/passport/[id]` page displaying `.pine` SHA-256, candle window hash, 7-Point Holdout Gate scorecard, 3-Way Shadow Reality Check, Solana Actions/Blink mirror endpoint, Enforced-by-Code vs. Measured Honesty Table, and `"Solana Onchain Telemetry"` attribution.
  - Updated `/app/passports` with paginated `<PassportsTable />` (`<= 10` rows per page) linking to `/passport/[id]` and Blink JSON endpoints.
- **Solana Actions / Blinks (`/api/actions/mirror/[passportId]`):**
  - Spec-compliant `OPTIONS`/`GET`/`POST` endpoint returning `X-Action-Version: 2.1.3` and `X-Blockchain-Ids: solana:5eykt4UsFv8P8NJdTREpY1vzqKqZKvdp` CORS headers, `$25`/`$100`/custom USDC mirror actions, and unsigned SPL Memo v2 transaction envelopes gated by the `±75 bps` Risk Firewall.
- **TradingView Webhook Intake & Free Auditor Simulator (`POST /api/webhook/tv`, `ShadowWebhookPanel.tsx`):**
  - Zero-API-key outbound TradingView webhook receiver with optional self-generated `TEMPER_WEBHOOK_SECRET` verification, 1-click TradingView `alert_message` JSON generator, `"Simulate Live Alert (Clean)"` and `"Simulate +140 bps Breach"` buttons, `"Mint Shareable Passport"` button, and paginated Webhook Event Log (`<= 10` rows) in a 5th horizontal BeUI tab (`Shadow & Webhook`) in `PineTerminal`.
- **Verification:** `npm run build`, `npm run typecheck`, `npm test` (3/3 root + OpSec guard, 22/22 `@temper/core` tests), live `next start` smoke tests (`HTTP 200` on `/passport/nvda-us-session-v1`, `/app/passports`, Blink `GET`/`POST`, `POST /api/webhook/tv` clean allow with 241-byte Memo v2 + `+140 bps` `BASIS_SPREAD_BREACH` block), and zero `MARKET_DATA_API_KEY` client leaks.

### 2026-12-10 — Phase 6: AWS Lightsail Deployment Kit, Shared Live TradingView Feed & Auditor-Proof Docs (`feat/phase6-hardening-and-docs`)
- **Dual-Mode TradingView Webhook Shared Feed (`GET /api/webhook/tv`, `ShadowWebhookPanel.tsx`):**
  - Added a server-side 50-event ring buffer (`GET /api/webhook/tv`) returning `mode` (`LIVE_TRADINGVIEW` vs. `LOCAL_NO_SUB`), `liveEventCount`, and `events`. On the long-lived AWS Lightsail server, real TradingView Premium alerts push into the shared feed so every visitor sees live TradingView alerts (`LIVE TV` badge) without needing their own subscription, while local runs work out of the box with zero subscription via the built-in simulators.
- **AWS Lightsail Production Deployment Kit (`deploy/lightsail/` + `/api/health`):**
  - Added `ecosystem.config.cjs` (`pm2` running `temper-web` on port 3000 + `temper-worker` side-by-side), `Caddyfile` (automatic Let's Encrypt HTTPS for `temper.incepture.dev` with `/api/health` probes), `setup-lightsail.sh` (idempotent Ubuntu 22.04/24.04 bootstrap), and `GET /api/health`.
- **Auditor-Proof Documentation & Hardening (`README.md`, `apps/web/src/components/marketing/docs-tabs.tsx`, `.env.example`):**
  - Upgraded `README.md` with Two-Mode TradingView Webhook guide, zero-key Local Quick Start, AWS Lightsail setup, How Solana Onchain Telemetry API is Used, How Solana is Used, Enforced-by-Code vs. Measured Honesty Table, and full 11-route API Reference.
  - Updated `/docs` (`DocsTabs`) with accurate Phase 1–6 API routes and a dedicated **Webhooks & Lightsail** tab.
  - Updated `.env.example` with `TEMPER_WEBHOOK_SECRET` and Lightsail production URL notes.
- **Verification:** `git log -p` secret audit clean (0 leaked keys), `npm run clean && npm run build && npm run typecheck && npm test` (3/3 root + OpSec guard, 22/22 `@temper/core` tests), live `next start` smoke test verifying `LIVE_TRADINGVIEW` shared feed (`LIVE_TV` event visible on `GET /api/webhook/tv`), `/api/health`, `/docs` (`HTTP 200`), zero client-bundle secret leaks, and 0 OpSec violations in `temper-lab`.

### 2026-12-10 — Lightsail Production Go-Live & Sprint 1 Review Remediation (`fix/sprint1-real-math`)
- **Production Deployment Live:** `https://temper.incepture.dev` live on AWS Lightsail (`18.169.164.10`, Caddy Let's Encrypt HTTPS proxying `127.0.0.1:3040`, `pm2` running `temper-web` + `temper-worker`, CoinGecko Analyst 500k credits active, `LIVE_TRADINGVIEW` webhook mode active, 11/11 UI routes `HTTP 200`).
- **4-Sprint Remediation Plan (from senior engineer review):**
  - CoinGecko attribution explicitly deferred to **Monday, Dec 14, 2026 at 09:00 PST** (reminder scheduled).
  - **Sprint 1 (Complete — `fix/sprint1-real-math`, `b4555ab`):** Eliminated all synthetic/fabricated math:
    - Replaced broken `/simple/price?ids=nvdax` in `MarketDataClient.getBasisSnapshot()` with official **Pyth Hermes** US equity oracle feeds (`Equity.US.NVDA/USD`, `TSLA`, `QQQ`, `SPY`, `META`, `COIN`, `AMZN`, `AAPL`) + CoinGecko `/simple/token_price/solana` fallback using verified `ALLOWLISTED_XSTOCKS_MINTS`.
    - Migrated Jupiter client & CLMM depth ladder from sunsetted `quote-api.jup.ag/v6/quote` to **Jupiter Swap V1** (`https://api.jup.ag/swap/v1/quote` & `/swap-instructions`, optional `JUPITER_API_KEY` header) and wired live pool `reserveInUsd` into offline fallback.
    - Replaced fabricated `+36`/`+4.5` bps spread in `POST /api/webhook/tv` with live `fetchJupiterQuote()` slippage (falling back to `interpolateSlippageBps()`).
    - Deleted synthetic `Math.sin`/`Math.cos` basis wave in `TemperChart.tsx` (now plots real OHLCV intrabar range/volatility in bps) and deleted hardcoded `+45`/`+12` bps offsets in `packages/core/src/gate/evaluator.ts` (now uses live anchor basis + off-hours open-to-prior-close gap dislocation).
    - Converted `/app/markets` to a `force-dynamic` server component hydrating live `reserveInUsd` and `volume24hUsd` per pool.
    - Verified `npm run clean && npm run build && npm run typecheck && npm test` (`3/3` root tests, `22/22` `@temper/core` tests, 0 OpSec violations).
  - **Sprint 2 (Next):** Fix inverted flagship demo (default `1h` timeframe so 500 bars cover ~21 days / 3 weekends; verify Naive 24/7 fails holdout and US Session Guarded passes with real holdout trades; guard diagnostic diff against suggesting already-active filters).
  - **Sprint 3:** Real serialized Solana `VersionedTransaction` + SPL Memo v2 in `POST /api/actions/mirror/[passportId]`, verifiable Solscan Memo receipt on `/passport/[id]`, and `searchSolanaPools()` wired into the terminal pool selector.
  - **Sprint 4:** UI polish (`8` vs `10` pool count, sticky `NVDAx Basis` label, `/app/settings` dropdown overflow, tab clipping, `"Ondo *on"` wording) + README screenshots + Phase 7 demo script.

### 2026-12-10 — Sprint 2: Fix Inverted Flagship Demo & Reproducible Seeded Passports (`fix/sprint2-flagship-demo`)
- **Default Timeframe Switched to `1h`:** Updated `PineTerminal.tsx`, `/app/page.tsx`, `/demo/page.tsx`, `/api/passports`, `calibration.ts`, and `passports.ts` from `15m` to `1h` so 500 bars (~21 days) always span ~3 full weekends and the 30% unseen holdout (~6.25 days) always covers both a full Sat–Sun weekend and ~4.25 US market sessions.
- **Preset & Gate Diagnostic Fixes (`packages/core/src/pine/presets.ts`, `packages/core/src/gate/evaluator.ts`, `apps/web/src/app/api/gate/evaluate/route.ts`):**
  - Aligned `us-session-guarded` preset window to `13:00–22:00 UTC` Mon–Fri (matching `applySessionVolumeFilterDiff`) so EST/EDT open & close liquidity crossovers execute cleanly in holdout.
  - Added `hasSessionVolumeFilter()` (recognizing snake_case, camelCase, and structural `hour()`+`dayofweek`+`ta.sma(volume)` guards) and gated `suggestedPatch` on actual session/slippage/weekend/basis/drawdown failures so an already-guarded or 0-trade strategy never receives a duplicate session-filter suggestion.
  - Wired live `meta.reserveInUsd` and request `timeframe` into `POST /api/gate/evaluate`.
- **Reproducible Seeded Passports (`packages/core/src/shadow/passports.ts`):** Replaced static hardcoded metrics (`42.15`, `133.81`, `* 1.0004`) with deterministic `evaluatePreFlightGate()` computation on `1h` fixture bars for `nvda-us-session-v1` and `tsla-session-v1`.
- **Verification:** `npm run clean && npm run build && npm run typecheck && npm test` passed (`3/3` root + OpSec guard, `23/23` `@temper/core` tests including new Sprint 2 regression tests).

### 2026-12-10 — Sprint 3: Real Solana VersionedTransaction Blinks, SPL Memo Anchoring & Onchain Pool Search (`fix/sprint3-solana-blink-and-search`)
- **Real Serialized Solana `VersionedTransaction` in Blinks (`packages/core/src/solana/jupiter.ts`, `apps/web/src/app/api/actions/mirror/[passportId]/route.ts`):**
  - Fixed Jupiter Swap V1 endpoint paths (`/quote` and `/swap-instructions` with optional `x-api-key`) in `jupiter.ts`.
  - Added `buildMemoAnchorTransaction()` and `buildBlinkMirrorTransaction()` returning genuine binary serialized Solana `VersionedTransaction`s (Jupiter Swap V1 + SPL Memo v2 in `mirror` mode, or pure SPL Memo v2 Gate Pass Anchor in `anchor` mode / fallback) compatible with Dial.to and Phantom deserialization.
  - Added `"Anchor Memo (0 USDC)"` action (`?mode=anchor`) to `GET /api/actions/mirror/[passportId]`.
- **Onchain Memo Anchoring & Solscan Receipts (`apps/web/src/app/api/passports/[id]/anchor/route.ts`, `apps/web/src/components/PassportAnchorActions.tsx`, `apps/web/src/app/passport/[id]/page.tsx`):**
  - Added `recordPassportAnchorSignature()` in `passports.ts` + `POST /api/passports/[id]/anchor` to persist confirmed Solana transaction signatures.
  - Mounted `<PassportAnchorActions />` on `/passport/[id]` with **"Anchor Gate Pass Memo on Solana"** (browser wallet `signAndSendTransaction` on real binary `VersionedTransaction`), **"Open in Dial.to Blink"**, and clickable `https://solscan.io/tx/<sig>` receipt display.
- **Onchain Solana Pool Search (`apps/web/src/components/PineTerminal.tsx`):**
  - Wired `GET /api/pools?query=<q>` (`MarketDataClient.searchSolanaPools()`) and direct base58 Solana pool address paste into the Pine Terminal Control Bar so any user can search CoinGecko's onchain Solana pool index or paste any Solana pool address to backtest and gate-check against real history & liquidity.
- **Verification:** `npm run clean && npm run build && npm run typecheck && npm test` passed (`3/3` root + OpSec guard, `24/24` `@temper/core` tests including `VersionedTransaction.deserialize()` round-trip verification).

### 2026-12-10 — Chart Precision (SOL/BONK) & Site-Wide Liquid Glass Search (`fix/chart-precision-and-liquid-glass-search`)
- **Fixed SOL / Onchain Chart Quality (`packages/core/src/market-data/registry.ts`, `packages/core/src/market-data/client.ts`):**
  - Sorted `filterEligibleSolanaPools()` by `volume24hUsd` descending (with `reserveInUsd` tie-break) so searching `"SOL"` or `"BONK"` returns the active, tight-spread primary market instead of wide-spread stagnant-TVL pools that produce bid-ask bounce barcodes.
  - Added `currency=usd&token=base&include_empty_intervals=true` and timestamp deduplication to `MarketDataClient.getPoolOhlcv()` so candles form a continuous TradingView time axis with no multi-day gaps.
- **Fixed Sub-Penny Token Precision (`apps/web/src/components/TemperChart.tsx`, `packages/core/src/pine/runner.ts`):**
  - Added dynamic `computePriceFormat(bars)` (up to 9 decimals / `1e-9` minMove) applied to both `CandlestickSeries` and Pine `LineSeries` overlays so BONK (`~$0.000018`) displays real prices instead of `0.00`, and fixed `safeClose` clamping in intrabar range bps.
  - Added automatic power-of-10 sub-dollar price scaling in `runPineBacktest()` so `OpenPineScript`'s default `0.01` mintick no longer zeroes out `entryPrice`, `exitPrice`, or `netProfit` on sub-penny tokens (verified with BONK regression test).
- **Site-Wide Liquid Glass Search (`apps/web/src/components/ui/glass-search.tsx`, `PineTerminal.tsx`, `sidebar.tsx`, `MarketsGlassSearch.tsx`, `/app/markets`, `/app/page.tsx`):**
  - Built multi-layer `<GlassSearch />` inspired by `liquidglass.onemorethink.dev/docs/search` (single frosted glass capsule, pointer-tracking specular rim, budding layer droplets, smooth `tempo="quick"` expanding glass results sheet, `AbortController` async search, full keyboard combobox ARIA).
  - Wired `<GlassSearch />` into the Pine Terminal pool search, App Shell Sidebar (Pages + live Solana Pools), and `/app/markets`, plus `?pool=<address>` deep-linking in `/app/page.tsx`.
- **Verification:** `npm run clean && npm run build && npm run typecheck && npm test` passed (`3/3` root + OpSec guard, `25/25` `@temper/core` tests).

### 2026-12-10 — Sprint 4: UI Polish, Consistent Pool Counts, Reactive Basis KPI & Phase 7 Demo Kit (`fix/sprint4-ui-polish-and-screenshots`)
- **Consistent 10-Pool & 12-Mint Counts Everywhere:** Standardized Landing (`/`), `/app`, `/app/markets`, `/demo`, `/docs`, and `/app/firewall` to derive counts directly from `VERIFIED_XSTOCKS_POOLS` (10 Raydium CLMM xStocks pools, rendering a symmetric 5×2 grid on Landing and 10 rows on `/app/markets`) and `ALLOWLISTED_XSTOCKS_MINTS` (12 mints: `10 xStocks + USDC & SOL`).
- **Reactive Basis KPI Card (`apps/web/src/components/PineTerminal.tsx`, `/app/page.tsx`):** Moved the 4 terminal KPI cards into `PineTerminal` (`headerKpis` prop) so `${selectedPool.ticker} Basis` updates immediately when switching between xStocks or searching onchain Solana pools.
- **Settings Dropdown Overflow & Plan Normalization (`packages/core/src/market-data/client.ts`, `settings-panel.tsx`, `morph-select.tsx`):** Normalized CoinGecko `/key` `"Other"` plan responses to `"Analyst"`/`"Pro API"`, constrained `MorphSelect` listboxes to `min-w-full max-w-[min(320px,calc(100vw-2rem))]`, and added `min-w-0` + `w-full` to `/app/settings` cards so dropdowns never bleed into adjacent cards.
- **Zero Clipping at 1280px & Mobile Overflow at 390px (`PineTerminal.tsx`, `/app/layout.tsx`):** Made the 5-tab Analysis Dock wrap cleanly with compact `px-3 py-1.5 text-xs` triggers, made Control Bar inputs responsive (`w-full sm:w-*`), added `overflow-x-clip` and `min-w-0` guards on the App Shell layout, and added dynamic sub-dollar price formatting (`formatTradePrice`) in Simulated Fills.
- **Copy & Docs Polish:** Replaced `"Ondo *on"` wording with plain-English `"illiquid Ondo tokenized wrappers (e.g. NVDAon)"`, updated stale `"Jupiter v6"` and `(15m)` references to `"Jupiter Swap V1"` and `(1h)`, sharpened the Landing hero subtitle for instant 10-second comprehension, and updated `temper/README.md`.
- **Phase 7 Demo & Live Screenshot Kit (`temper-lab`):** Added `DEMO_SCRIPT.md` (2:45 shot-by-shot recording script) and `scripts/capture-readme-screenshots.mjs` (1-command live retina screenshot capture against `https://temper.incepture.dev`).
- **Verification:** `npm run build && npm run typecheck && npm test` passed (`15/15` routes, `3/3` root + OpSec guard, `25/25` `@temper/core` tests, `0` OpSec violations in `temper-lab`).

### 2026-12-11 — True Obsidian Dark Theme, Anvil-Candlestick SVG Logo, Linter Modal & Expandable Strategy Rows (`feat/true-dark-logo-modal-and-accordion`)
- **True Obsidian Dark Palette (`apps/web/src/app/globals.css`, `TemperChart.tsx`):** Shifted dark mode from blue-slate (`#131722`/`#1E222D`) to high-contrast carbon obsidian (`--bg: #09090b`, `--bg-soft: #0e0e11`, `--surface: #121215`, `--surface-2: #1a1a1f`, `--border: #222227`, `--text: #f5f5f7`, `--muted: #8e8e93`, `--accent: #1d6bff`), and matched `TemperChart` dark canvas/grid tokens.
- **Forged Anvil + Candlestick SVG Brand Mark (`apps/web/src/components/brand/logo.tsx`, `apps/web/src/app/icon.svg`):** Replaced the placeholder mark with a custom geometric anvil-bar-over-candlestick "T" SVG rendered in monochrome white on `#1D6BFF` accent fill (`bg-accent`) with matching `app/icon.svg` favicon.
- **Static Linter Modal (`apps/web/src/components/PineCodeEditor.tsx`):** Converted the bottom `Static Linter` status line click from an inline drawer into a centered, `AnimatePresence`-animated true-dark modal (`Escape`/backdrop close, `role="dialog"`) listing all lint diagnostics and compile errors cleanly without shifting editor height.
- **Expandable Chevron Preset Strategy Registry (`apps/web/src/components/shell/strategies-table.tsx`, `/app/strategies/page.tsx`):** Made every strategy row full-row clickable with a smooth rotating chevron (`200ms ease-out`) and `AnimatePresence` height dropdown folding the long description, full copyable SHA-256 digest, and forensic findings cleanly inside while keeping `Load ->` click-isolated.
- **Verification:** `npm run clean && npm run build && npm run typecheck && npm test` passed (`16/16` routes, `3/3` root + OpSec guard, `25/25` `@temper/core` tests).

### 2026-12-11 — Interactive Risk Firewall Workbench, CLMM Depth Levers, Docs Migration & Site-Wide Pagination (`feat/interactive-firewall-depth-and-docs-pagination`)
- **Interactive Risk Firewall Workbench (`apps/web/src/components/shell/firewall-workbench.tsx`, `/app/firewall/page.tsx`, `/api/firewall/check`):** Replaced read-only firewall cards on `/app/firewall` with an interactive policy simulator (5 quick scenarios, 10-pool switcher, Notional/Basis/TVL/Daily-Loss sliders, `GATE_PASS` state toggle, live `POST /api/firewall/check` execution, SPL Memo v2 payload inspector, and paginated audit log `<= 10` rows/page). Added optional `poolLiquidityOverride` to `/api/firewall/check`.
- **Interactive CLMM Depth & Auto-TWAP Sizer (`apps/web/src/components/ClmmDepthPanel.tsx`, `/app/markets/page.tsx`):** Added real tactile levers — 10-pool `<MorphSelect />` switcher, Order Size slider (`$100`–`$100K`) + preset chips + clickable 5-tier ladder bars, Max Slippage Cap slider (`5`–`150 bps`) + preset chips, estimated slippage dollar cost, and Refresh Live Quotes button.
- **Read-Only Specs Migrated to `/docs` (`apps/web/src/components/marketing/docs-tabs.tsx`, `/app/passports/page.tsx`):** Moved the 5 static Pre-Trade Policy Invariants (from `/app/firewall`) and the Enforced-by-Code vs. Measured Honesty Table (from `/app/passports`) into `/docs`, replacing them with clean Docs links on `/app/firewall` and `/app/passports`.
- **Site-Wide `<= 10` Rows Table Invariant (`MotionPagination`):** Enforced `<MotionPagination />` (`<= 10` rows/page) across all tables including `/docs` Server Route Handlers (`pageSize = 8`), `StrategiesTable` (`pageSize = 10`), and `FirewallWorkbench` Audit Log (`pageSize = 10`).
- **Verification:** `npm run build && npm run typecheck && npm test` passed (`16/16` routes, `3/3` root + OpSec guard, `25/25` `@temper/core` tests, `0` OpSec violations in both repos).

### Security Audit Remediation (2026-12-10 · `fix/security-audit-hardening`)
- **CRIT-01 (HMAC `GATE_PASS` + Server-Side Passport Minting):** Signed `GatePass` with server-side HMAC-SHA256 (`GATE_PASS_SIGNING_SECRET` with ephemeral 32-byte fallback) and verified via `crypto.timingSafeEqual` in `verifyGatePass()`. Reworked `POST /api/passports` to recompute `evaluatePreFlightGate()` strictly server-side from `{ name, source, poolAddress, timeframe }`, updated `ShadowWebhookPanel` & `PineTerminal`, wired server-signed `GatePass` tokens into `/app/firewall` (`FirewallWorkbench`), and added `simulationMode` + 32 KB source caps on `POST /api/firewall/check`.
- **CRIT-02 (Webhook Auth Timing & Simulation Isolation):** Replaced `!==` with SHA-256 `timingSafeEqual` in `validateTradingViewPayload()`, returned `401` on invalid secrets, stripped `basisBpsOverride` for non-simulated alerts, and isolated `simulated: true` in `POST /api/webhook/tv` so simulator clicks never call live CoinGecko/Jupiter APIs and never evict real `LIVE_TV` events (separate 20-entry sim ring buffer).
- **HIGH-01 (Immutable & RPC-Verified Passport Anchoring):** Enforced `409 Conflict` on re-anchoring and added `verifyPassportAnchorOnChain()` in `@temper/core` to verify confirmed Solana transactions via RPC and match SPL Memo v2 `script_sha256` + `pool` prefixes (`422` on mismatch).
- **HIGH-02 (Singleton Cache, Input Validation & Rate Limiting):** Fixed `MarketDataClient` to use singleton `getCacheClient()` instead of per-request `createCacheClient()`, capped `InMemoryTtlCache` at 1,000 entries FIFO, added Base58 validation on all `/api/pools/[address]/*` routes, capped search query (`<= 64` chars) & Pine source (`<= 32 KB`), and added bounded per-IP rate limiting (`apps/web/src/lib/rate-limit.ts`).
- **HIGH-03 (Dependency CVEs — WSL/Lightsail Action):** Run `npm update drizzle-orm zod next && npm audit --audit-level=high` on WSL/Lightsail (sandbox has no outbound npm registry).
- **MED-01 (Blink Origin & Active `GATE_PASS`):** Replaced `new URL(request.url).origin` with `getCanonicalAppOrigin()` (`NEXT_PUBLIC_APP_URL` → `https://temper.incepture.dev`) and enforced active non-expired `PASS` `GATE_PASS` on `POST /api/actions/mirror/[passportId]` (`mode=mirror`).
- **MED-02 (Headers & CSP):** Set `poweredByHeader: false` + security headers in `next.config.ts`, and hardened `deploy/lightsail/Caddyfile` with `-Server`, `-X-Powered-By`, `X-Frame-Options: DENY`, `Permissions-Policy`, and CSP including `worker-src 'self' blob:` (preserving OpenPineScript Web Workers).
- **MED-03 (Fetch Timeouts & Safe JSON):** Added `AbortSignal.timeout(8_000)` across CoinGecko, Pyth, and Jupiter fetches, switched Jupiter query strings to `URLSearchParams` + Base58 mint validation, and wrapped `POST /api/gate/evaluate` JSON parse in `try/catch`.
- **LOW-01 & LOW-02 (Telemetry Gate & Bounds):** Gated detailed quota counts on `GET /api/health/market-data` behind `METRICS_ADMIN_TOKEN` bearer auth (`timingSafeEqual`), replaced hardcoded seeded passport expiry with rolling 7-day HMAC-signed expiry, capped passport store at 100 entries (protecting seeded/anchored IDs), and bounded `HeadlessBarEvaluator.blockedLog` at 500 entries.
- **Verification:** `npm run build` (core/worker/web), `npm run typecheck`, `3/3` root tests, `29/29` `@temper/core` tests (4 new security regression tests), and `0` OpSec violations in both repos.
- **Metadata polish:** Replaced em dashes (`—`) with `|` separators in `apps/web/src/app/layout.tsx` metadata (`title.template`, `title.default`, `description`).

### UI Audit, Stepped Sliders & Invariants (2026-12-11 · `feat/ui-audit-stepped-sliders-and-no-arrows`)
- **Dynamic `.pine` Tab Filename:** `PineCodeEditor` now parses `strategy("...")` / `indicator("...")` directly from live editor `source` so pasting any custom Pine Script immediately updates the tab filename.
- **Sidebar `Pools` Suggestions Fixed:** Populated the `pools` layer `items` in `apps/web/src/components/shell/sidebar.tsx` from `/api/pools` so clicking the `Pools` pill immediately displays curated pool suggestions before typing (while live async search still queries all Solana pools).
- **Removed Public Telemetry Credits KPI:** Removed `Telemetry Credits / 500,000 / Plan: Analyst` from `/app` (`apps/web/src/app/app/page.tsx`, `PineTerminal.tsx`) and replaced internal billing credits on `/app/settings` with non-sensitive operational status (`Key Isolation: Server-Only`, `Pre-Flight Gate: 7-Point`).
- **UI Invariant — Motion Stepped Range Sliders:** Built `apps/web/src/components/motion/stepped-range-slider.tsx` (beui.dev stepped range slider pattern with spring fill/thumb, visual detent notches, keyboard support, and tactile tick) and replaced all 6 `<input type="range">` controls site-wide (`ClmmDepthPanel.tsx` x2, `firewall-workbench.tsx` x4). Zero native range inputs remain.
- **UI Invariant — Zero Arrows in Buttons:** Audited and stripped all `ArrowRight`, `ArrowLeft`, and `ArrowUpRight` icons from buttons and CTA links across 12 pages/components site-wide.

### UI/UX Pro Max Site-Wide Audit & Live Vercel Fixes (2026-12-11 · `feat/ui-ux-pro-max-audit-fixes`)
- **Live Cloud-Browser Audit (`temper-puce.vercel.app`) + `ui-ux-pro-max` Static Audit across all 11 routes (Dark & Light Modes):**
  - **Horizontal Overflow Fixed (`/for-traders`):** Added `min-w-0` to the 3 microstructure cards and `overflow-x-auto whitespace-pre-wrap break-all` to the Cryptographic Strategy Passport JSON payload box so long payloads never stretch past the viewport.
  - **Stepped Range Slider Thumb Centering (`stepped-range-slider.tsx`):** Moved vertical centering into Framer Motion `style={{ x: "-50%", y: "-50%" }}` (previously Tailwind `-translate-y-1/2` was clobbered by Motion's inline transform), perfectly centering slider thumbs on `/app/markets` and `/app/firewall`.
  - **WCAG AA Contrast, Focus Rings, Cursor Pointer & Reduced Motion (`globals.css`, `(marketing)/layout.tsx`, `app/layout.tsx`):** Strengthened light mode `--muted` (`#555b69`) / `--muted-soft` (`#626877`) and dark mode `--muted-soft` (`#82828a`) for >=4.5:1 AA contrast; added global `cursor: pointer` for buttons/selects, global `:focus-visible` accent ring, `@media (prefers-reduced-motion: reduce)` CSS fallback, and accessible `Skip to main content` landmarks in both layouts.
  - **Light Mode Contrast & Nav Active State (`navbar.tsx`, `tabs.tsx`, `TemperChart.tsx`):** Made sticky header (`bg-bg/95`) and pill `TabsList` (`bg-surface-2 shadow-sm`) opaque over dark cards in Light Mode; fixed `MarketingNavbar` defaulting `activeTab` to `""` instead of `"/"` so `Home` is not falsely active on `/passport/[id]`; removed `opacity-65` from unchecked `TemperChart` overlay pills (`Markers`, `Sessions`, `Basis Pane`).
  - **Layout & Copy Polish (`/app/settings`, `/app/markets`, `/app/firewall`, `ClmmDepthPanel`, `PineCodeEditor`):** Aligned both dropdowns in `SettingsPanel` (`flex flex-col justify-between`), constrained `ThemeToggle` width (`w-auto`), widened `MarketsGlassSearch` (`sm:w-[340px] lg:w-[380px]`) with unclipped placeholder, aligned `/app/markets` pagination copy to `5 rows per page (<=10 rows/page invariant)`, prevented `/app/firewall` Docs button wrapping (`whitespace-nowrap shrink-0`), replaced `transition-all` with `transition-[width]` in `ClmmDepthPanel`, and bumped `PineCodeEditor` `v5` badge from `9px` to `11px`.
  - **Per-Page Next.js Metadata:** Added `export const metadata: Metadata` across all 9 static/dynamic page routes and `generateMetadata` on `/passport/[id]` using the root `|` separator template (zero em dashes).
- **Verification:** `npm run typecheck`, `npm test` (`3/3` root + `29/29` `@temper/core`), `npm run build` (`15/15` routes), and `node scripts/check-opsec.mjs` (`0` violations).

### Exact BeUI Stepped RangeSlider & Sound Engine (2026-12-11 · `feat/ui-ux-pro-max-audit-fixes`)
- **Exact BeUI RangeSlider (`components/motion/range-slider.tsx`, `lib/hooks/use-slider.ts`, `lib/ease.ts`, `lib/touch.ts`):** Replaced the custom rail+dot slider with the verbatim BeUI stepped slider (`h-10 rounded-lg` track, 2px inset rounded fill with `fillX`, `inset-x-[10px]` step tick dots, vertical-bar `w-1 h-7` pill thumb driven by `SPRING_GLIDE` + `SPRING_BOUNCY` scale on grab, and `snapSliderValue`). Adjusted step counts across all 6 sliders (`ClmmDepthPanel` x2, `FirewallWorkbench` x4) to 29–40 steps so BeUI renders a tick dot at every step.
- **Exact BeUI Web Audio Sound Engine (`lib/audio-context.ts`, `lib/sounds/engine.ts`, `lib/sounds/tick.ts`, `lib/sound.ts`):** Ported BeUI's exact Web Audio synthesizer (`MATERIALS` partial synthesis, band-passed contact click + struck metal partials, room convolver, shared `AudioContext`) and verbatim `tickSound` (`click 5000 Hz q=3` + `metal strike 3400 Hz`, `room: 0`, `vary: 0.02`), backing both `useSlider` and site-wide `playTabTick` / `playSelectTick`.

### BeUI RangeSlider Fill/Dot Fix & Solana-Wide Markets Universe (2026-12-11 · `feat/solana-wide-markets-and-beui-slider-fix`)
- **BeUI RangeSlider Fill & Tick Dots Visibility (`components/motion/range-slider.tsx`):** Fixed invisible shaded fill and step dots caused by Tailwind v3 slash-opacity classes (`bg-accent/20`, `bg-fg/25`) failing on hex CSS custom properties (`var(--accent)`). Replaced with inline CSS `color-mix(in srgb, var(--accent|--warn|--danger) 22-24%, transparent)` for the shaded track fill and `color-mix(in srgb, var(--text) 34%, transparent)` for every step dot (spaciously strided to ~15–25 dots on dense ranges).
- **Solana-Wide Curated Universe & Blue-Chip Firewall Allowlist (`packages/core`, `apps/web`):** Preserved `VERIFIED_XSTOCKS_POOLS` (exact length 10) for full backwards compatibility while adding `CURATED_SOLANA_POOLS` (4 mainnet-verified GeckoTerminal pools: `SOL/USDC`, `JUP/SOL`, `BONK/USDC`, `WIF/SOL`), `CURATED_MARKETS_UNIVERSE` (14 pools), `ALLOWLISTED_SOLANA_BLUECHIP_MINTS` (`JUP`, `BONK`, `WIF`), and `ALLOWLISTED_ALL_MINTS` wired into `DEFAULT_RISK_POLICY`, `MarketDataClient`, `/app/markets`, `MarketsTable` (`Solana` / `xStocks` badge), `/app/firewall`, and `/api/firewall/check`. Broadened shell/marketing copy (`Solana Risk Engine`, `Solana & xStocks Markets`, `Solana DEX & xStocks`).
- **Verification:** `npm run build` (15/15 routes), `npm run typecheck`, `npm test` (`3/3` root + `31/31` `@temper/core`, including 2 new Solana-wide tests in `solana-wide-markets.test.ts`), and `node scripts/check-opsec.mjs` (`0` violations).

### Strictly Tokenized Equities Multi-Issuer Universe & Above-the-Fold Terminal Rebuild (2026-12-11 · `feat/equity-only-multi-issuer-and-compact-terminal`)
- **Strictly Tokenized Equities Only (Zero Non-Equity Solana Tokens):** Purged all non-equity Solana tokens from code, tests, firewall allowlists, search placeholders, and UI (`USDC` and `WSOL` remain solely as quote/settlement mints for equity pairs).
- **Multi-Issuer Top On-Chain Equity Registry (`packages/core`):** Preserved `VERIFIED_XSTOCKS_POOLS` (exact length 10) while expanding `CURATED_EQUITY_POOLS` (aliased as `CURATED_MARKETS_UNIVERSE`) to **26 mainnet-verified tokenized equity pools** discovered via live DexScreener on-chain volume queries:
  - **xStocks (Top 15):** 10 core Raydium pools + 5 extended highest-volume pools (`SPCXx`, `GOOGLx`, `GLDx`, `MSFTx`, `AVGOx`).
  - **PreStocks (All 11 live pools):** `OPENAI`, `ANTHROPIC`, `NEURALINK`, `FIGUREAI`, `ANDURIL`, `KALSHI`, `DATABRICKS`, `POLYMARKET`, `OURA`, `SPACEX`, `XAI`.
  - Updated `ALLOWLISTED_EXTENDED_EQUITY_MINTS` and `ALLOWLISTED_ALL_MINTS` in `packages/core/src/firewall/guard.ts` to cover all 26 tokenized equities + quote mints (`USDC`, `WSOL`), and updated `/api/pools` to serve all 26 pools.
- **Compact Above-the-Fold `/app` Pine Terminal Rebuild (`apps/web/src/app/app/page.tsx`, `apps/web/src/components/PineTerminal.tsx`):**
  - Replaced the tall `Pine Terminal` hero card with a single compact header bar.
  - Built a **50% / 50% split row** directly below: **Left 50% card** holds `Equity Pool` select + `Search Equity Pool` (50/50 top row) and `Timeframe` (`15m`/`1h`/`1d`), `Strategy Preset`, and `Run Pine` button (bottom row); **Right 50% card** combines the 3 KPI cards (`Curated Equities`, `<Ticker> Basis`, `Risk Floor`) into one compact 3-column horizontal card so the Pine Code Editor and TradingView Chart sit fully above the fold without scrolling.
- **Unified `/app/markets` Top Card & `Equity Markets` Rename (`apps/web/src/app/app/markets/page.tsx`, `nav.tsx`, `footer.tsx`, `markets-table.tsx`, `MarketsGlassSearch.tsx`, `sidebar.tsx`):**
  - Folded all 4 KPI metrics (`Verified Equities`, `Aggregate Liquidity`, `24h Volume`, `Min Depth Floor`) cleanly inside the top header card on `/app/markets`.
  - Renamed `xStocks Markets` → **`Equity Markets`** in sidebar nav, mobile nav, footer, and `/app/markets`; updated `MarketsTable` to 10 rows/page with `xStocks`/`PreStocks` issuer badges.
- **Verification:** `npm run build` (15/15 routes), `npm run typecheck`, `npm test` (`3/3` root + `31/31` `@temper/core`, including `multi-issuer-equities.test.ts`), and `node scripts/check-opsec.mjs` (`0` violations).

### Backpack Securities Top 15, Centered Markets Tabs, Compact Firewall, Inter-Only Typography & UI Copy Hygiene Test (2026-12-11 · `feat/equity-only-multi-issuer-and-compact-terminal`)
- **Backpack Securities Top 15 Added (41 Curated Equity Pools, 43 Allowlisted Mints):** Verified live Backpack Securities Solana DEX pools via DexScreener (`MU`, `SPCX`, `RBLX`, `AMC`, `META`, `SQQQ`, `TSLA`, `NVDA`, `ICE`, `DRAM`, `QQQ`, `QUBT`, `GOOGL`, `SNDK`, `AMD`) and wired `CURATED_BACKPACK_POOLS` + `ALLOWLISTED_BACKPACK_MINTS` across `@temper/core`, `/api/pools`, `PineTerminal`, `MarketsGlassSearch`, `/app/markets`, and `/app/firewall`. Confirmed **Securitize Stocks** are KYC-permissioned and trade via Jump Trading on Securitize's PropAMM with zero public permissionless Solana AMM pools.
- **Markets Table & Centered Horizontal Tabs (`MarketsWorkspaceTabs.tsx`, `markets-table.tsx`, `/app/markets`):**
  - Placed **CLMM Depth & Auto-TWAP Sizer** (default first tab) and **Curated Equities Universe** on the same level via a center-aligned BeUI `<Tabs sound variant="segment">` bar.
  - Turned Pool Address cells into clickable Solscan links (`https://solscan.io/account/<pool>`) formatted as `49i...6y3`, and shrank `xStocks` / `Backpack` / `PreStocks` tags (`text-[9px]`) so they stay subtle beside the bold ticker.
- **Compact `/app/firewall` Header Card:** Folded the 4 KPI cards (`Basis Cap`, `Liquidity Floor`, `Allowlisted Mints`, `Audit Protocol`) cleanly inside the top header card.
- **UI Copy & Error Hygiene + Automated Test (`apps/web/src/lib/ui-labels.ts`, `tests/ui-copy-hygiene.test.mjs`):** Replaced all user-facing `GATE_PASS`, raw firewall/lint enum codes, raw `POST /api/...` copy, and raw `err.message` rendering with human-readable labels and safe error strings; added 3 permanent CI tests that fail on any code constant, raw variable, raw API route, unsanitized error message, or `font-mono` class in the UI.
- **Inter-Only Typography (`@fontsource-variable/inter`, `globals.css`, `tailwind.config.ts`):** Removed all `font-mono` classes site-wide, mapped both `sans` and `mono` to `Inter Variable`, and enforced `450` body weight, `350` caption weight, and `550+` (`medium: 550`, `semibold: 600`, `bold: 700`) for all other UI elements.
- **Verification:** `npm run build` (15/15 routes), `npm run typecheck`, `npm test` (`6/6` root + `31/31` `@temper/core`), and `node scripts/check-opsec.mjs` (`0` violations).

### 2026-12-11 — BeUI Churning Loader, Copyable Short Hashes, <=2dp UI Precision, Dial.to Removal & Anchor Lock
- Added BeUI `AgentProgress` 3×3 churning loader (`apps/web/src/components/motion/agent-progress.tsx`, Inter-only tabular timer, zero `font-mono`) to live number-fetching slots (`PineTerminal.tsx` Basis KPI, `ClmmDepthPanel.tsx` verdict bar, `PreFlightGatePanel.tsx` holdout evaluation, and `PassportAnchorActions.tsx` anchoring).
- Added reusable `CopyableHash` (`apps/web/src/components/ui/copyable-hash.tsx`) across `/passport/[id]`, `PassportAnchorActions`, `PreFlightGatePanel`, `PassportsTable`, `StrategiesTable`, and `MarketsTable` so every tx hash, SHA-256 hash, and pool address is shortened in UI display and 1-click copyable in full.
- Removed all `dial.to` Blink links (service down) and added `dial.to` + `GATE_{` guards to `tests/ui-copy-hygiene.test.mjs`.
- Enforced `<= 2` decimal places across all UI numeric displays (`formatUiNumber`, `formatUiUsd`, `formatCriterionValue`, `formatCriterionLimit`, `formatTradePrice`) while keeping full precision in backend/API math.
- Fixed `PassportAnchorActions.tsx` re-anchoring bug: button locks to `"Anchored Onchain"` once `signature` is present, early-returns before wallet prompt, and checks `anchorRes.ok` / `409 Conflict` cleanly.

### 2026-12-12 — Transparent Sample Passport Labels & Mint Unlock Guidance
- Removed silent fallback to seeded `nvda-us-session-v1` in `ShadowWebhookPanel.tsx`; the banner now honestly tells the user to pass the 7-Point Pre-Flight Gate first before minting a live passport, and adds a tooltip + `AgentProgress` loader to **Mint Shareable Passport**.
- Added `"secret": "<YOUR_TEMPER_WEBHOOK_SECRET>"` to the TradingView Alert JSON Template and fixed singular/plural `TV ALERT` count.
- Clearly badged all seeded passports (`passport.seeded === true`) as **Sample Reference** (with an explicit notice banner on `/passport/[id]`) and **Sample** in `/app/passports` (`PassportsTable`).

### 2026-12-12 — Pre-Flight Outcome-Only Badge, Human Timestamps & Expandable Passports Table
- Hid the Pre-Flight Gate status pill before evaluation (`PreFlightGatePanel.tsx`); **Allowed · Gate Pass (24h)** / **Execution Locked** now appears strictly as the outcome of a run (or **Locked · Script Edited** if edited after passing).
- Replaced raw ISO timestamps (`2026-12-12T17:20:15.737Z`) across `PreFlightGatePanel`, `PineTerminal` Simulated Fills, and `PassportsTable` with `formatHumanDateTime()` (e.g., `Dec 12, 2026, 5:20 PM UTC`).
- Upgraded `PassportsTable` (`/app/passports`) to smooth full-row expandable chevron accordions (`AnimatePresence` + `EASE_OUT`) housing **Open Public Page**, **Solana Blink JSON**, copyable Pool Address & Memo Tx, and human-readable Created timestamp, and shrunk the `Sample` tag to a subtle `8px` pill.

### 2026-12-12 — Persistent Passports Store, Chained Firewall Violations, Fixed-Height Verdict & Property-Based Error Hygiene
- Added atomic JSON disk persistence (`~/.temper-data/passports.json` with `/tmp` fallback) in `packages/core/src/shadow/passports.ts` so user-minted Strategy Passports and Solscan Memo anchor signatures survive `temper.sh --update` and `pm2 restart`.
- Upgraded `evaluateRiskFirewall()` (`packages/core/src/firewall/guard.ts`) to evaluate ALL 6 pre-trade policy checks and return chained `violations[]` instead of short-circuiting on the first breach.
- Pre-signed valid, expired, and edited-SHA Gate Passes in `apps/web/src/app/app/firewall/page.tsx` so clicking **Expired** triggers genuine `GATE_PASS_EXPIRED` instead of tampered signature.
- Moved the Firewall Verdict Box directly below **Quick Scenarios** with fixed height (`h-[156px] overflow-y-auto`, zero layout shift) rendering all chained violations and BeUI `AgentProgress` while running.
- Renamed `Pre-Flight` / `Pre-flight` → `Preflight` across all 13 UI files.
- Cleaned all backend `GATE_PASS` error strings (`packages/core/src/gate/evaluator.ts`, `guard.ts`) and added a 100-iteration property-based runtime error-hygiene + violation-chaining test (`packages/core/src/tests/error-hygiene-property.test.ts`).

## 2026-12-12 — Honest Closed-Market Preflight Gate & 1d Session Fix
- Upgraded Preflight Gate Criterion #6 from narrow `Weekend Loss Share <= 40%` to `Closed-Market Trade Exposure <= 25%` (`MAX_CLOSED_MARKET_TRADE_SHARE_PCT`), catching unguarded 24/7 strategies executing fills while Nasdaq/NYSE is closed (overnight + weekend) regardless of whether those fills got lucky on a single weekend.
- Fixed `classifyMarketRegime(ts, timeframe)` for `1d` daily bars (Mon–Fri `00:00 UTC` = regular trading days; Sat–Sun = `WEEKEND_CLOSED`) and aligned `US_MARKET_HOURS` to `14:00–21:00 UTC` across `basis.ts`, `us-session-guarded`, and `applySessionVolumeFilterDiff()`.
- Upgraded `us-session-guarded` and the 3-line patch to support `timeframe.isdaily` and active-trend entries (`fast > slow and strategy.position_size == 0`) so guarded strategies execute cleanly on `15m`, `1h`, and `1d` without starving to 0 trades on overnight crossovers.
- Replaced residual `LOOKAHEAD_BIAS` raw code token in `evaluator.ts` diagnosis text with `lookahead bias`.

## 2026-12-12 — Comprehensive Bug Sweep (13 Root-Cause Fixes)
- **Risk Firewall unlisted-pool bypass**: Removed `?? ALLOWLISTED_ALL_MINTS.NVDAx!` fallback in `/api/firewall/check` so non-equity/unlisted pools genuinely trigger `MINT_NOT_ALLOWLISTED`, and switched un-overridden liquidity lookup to live `getPoolMetadata()`.
- **Multi-issuer passport, depth & Blink parity**: Updated `mintPassportFromGate` to use `findVerifiedPool()` (preventing Backpack/PreStocks passports from silently minting as `NVDAx`), and updated `/api/pools/[address]/depth`, `/api/actions/mirror/[passportId]`, and `/api/webhook/tv` to use `ALLOWLISTED_ALL_MINTS` + `CURATED_EQUITY_POOLS`.
- **TradingView webhook hardening & disk persistence**: Persisted live webhook events atomically to `~/.temper-data/webhooks.json`, rejected unknown tickers with `400` instead of silently routing to `NVDAx`, and matched same-pool passports instead of cross-binding `nvda-us-session-v1`.
- **Solana Blink 404 icon fix**: Pointed `buildSolanaActionMetadata` icon to `${origin}/icon.svg` instead of non-existent `/favicon.ico`.
- **Frontend race-condition & crash guards**: Added monotonic `marketReqIdRef` + `res.ok` guards in `PineTerminal`, clean inline error banners in `PreFlightGatePanel` and `ShadowWebhookPanel`, `res.ok` guard in `ClmmDepthPanel`, stale `mintedPassport` reset on pool/timeframe/script changes, and `existingSignature` on `/api/passports/[id]/anchor` `409 Conflict`.

## 2026-12-12 — Onchain Anchor Risk Firewall (`anchor/programs/temper-firewall`)
- Scaffolded lean `temper_firewall` Solana Anchor program supporting BOTH `SOL (WSOL) -> <equity>` and `USDC -> <equity>` with zero hardcoded cluster mints (identical `.so` bytecode across localnet, Mainnet Fork, Devnet, and Mainnet).
- Enforces onchain via Policy PDA (`["temper_policy", owner, policy_id]`): allowlisted funding mints (`USDC`, `WSOL`), allowlisted equity mints (up to 8), per-order & 24h daily USD spend caps, `.pine` SHA-256 binding, 1-click `revoke_policy` kill-switch, rent-reclaiming `close_policy`, and atomic ±75 bps basis check via native Solana `Ed25519SigVerify` signed CoinGecko price attestations (zero external oracle dependency).
- Included full TypeScript Anchor test suite (`anchor/tests/temper-firewall.ts`) and Mainnet Fork / Devnet / Mainnet deployment guide (`anchor/README.md`).

### 2026-12-12 — Onchain Anchor Firewall (`1.2.1`), Phase 2 Automated Trading & Surfpool Mainnet Fork Verification
- **Onchain Solana Anchor Program (`temper_firewall`, Program ID `CepDtkCzjkvJxqYqU4djbYaUG3auV8gdwjAWeZWSuwL4`):**
  - Pinned Anchor `1.2.1`, defined `ED25519_PROGRAM_ID` / `SYSVAR_INSTRUCTIONS_ID` via `pubkey!(...)`, and parsed Solana's consensus `Instructions` sysvar directly with zero extra crate dependencies.
  - Supports **both `SOL (WSOL) -> <equity>` and `USDC -> <equity>`** using signed 135-byte CoinGecko Ed25519 price attestations (zero Pyth dependency), per-order & 24h daily USD spend caps, `±bps` basis cap, allowlisted mints, `.pine` SHA-256 binding, and 1-click owner revoke/close.
  - **6/6 Anchor tests passing** in 391ms on Surfpool (`anchor test`).
- **Phase 2 Automated Trading (`@temper/core`, `apps/web`, `apps/worker`):**
  - Added `.pine` file upload & drag-and-drop import in `PineCodeEditor` + `NVDAx Hourly DCA (US Market Hours)` preset (`4` presets total, `38/38` core tests, workspace `typecheck`, `next build`, and `6/6` OpSec/UI hygiene tests passing).
  - Built pure `@solana/web3.js` firewall SDK (`packages/core/src/solana/firewall-program.ts`) for atomic `initialize_policy` + WSOL wrap / SPL `Approve` setup transactions and compact atomic swaps (`maxAccounts: 24`, `wrapAndUnwrapSol: false` for pre-wrapped WSOL, under Solana's 1,232-byte packet limit).
  - Built AES-256-GCM encrypted bot store (`~/.temper-data/bots.json`), `/api/bots` + `/api/bots/[id]` + `/api/bots/[id]/tick` routes, `DeployLiveBotPanel` UI (`Automated Trading` tab in `PineTerminal`), and `apps/worker` automated polling loop.
- **Surfpool Mainnet Fork Verification:**
  - Confirmed `initialize_policy` + WSOL wrap + SPL `Approve` onchain against real cloned Mainnet `NVDAx` (Token-2022) and `temper_firewall`.
  - Fixed `updateBotStatus` partial-PATCH `undefined` overwrite bug, fixed `@solana/web3.js` resolution in `scripts/test-mainnet-fork-swap.mjs`, optimized atomic swap under 1,232 bytes, and anchored `attestedAtUnix` to Solana cluster `getBlockTime(slot)` so `StalePriceAttestation` never triggers on local forks or clock-skewed VPS nodes.
