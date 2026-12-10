# BUILD_PLAN.md — Temper Phased Build Plan

**Target Event:** Solana xStocks Release — *Solana xStocks Trading & Risk Engine*  
**Build Window:** v1 Sprint (Release close Target Release)  
**Workflow:** Cloud-Mode (`temper-lab` for internal docs/memory, `temper` for public production code via feature branches + PRs + CI)

---

## Phase 0 — Workspace Setup, Governance & Repo Bootstrap (Dec 8–9) [COMPLETE]
**Branches:** `chore/phase0-workspace-setup` (`temper-lab`) · initial `main` bootstrap (`temper`)

### Deliverables
- **`temper-lab`:** `AGENTS.md`, `BUILD_PLAN.md`, `MEMORY.md`, `FRICTION_LOG.md`, `ORCHESTRATOR.md`, `Cloud-Mode.md`, `handoffs/`, `prompts/`, and WSL scripts (`scripts/fetch-temper-bundles.sh`, `scripts/apply-temper-bundles.sh`).
- **`temper`:** Initial monorepo root (`package.json` with `clean`, `build`, `typecheck`, `test` scripts), `.gitignore`, `.env.example` (zero secrets), `.github/workflows/ci.yml` (Node 20 CI gate), and initial `README.md` with Market Data attribution and Honesty Table skeleton.

### Exit Gate
- `npm run clean && npm run build && npm run typecheck && npm test` passes cleanly in `temper`.
- Both bundles verified (`git bundle verify`) and packaged as `.bundle.zip`.
- `origin/main` bootstrapped on `temper` with green GitHub Actions CI.

---

## Phase 1 — Monorepo App, Market Data Data Layer & Verified Fixtures (Day 1 · Dec 9) [COMPLETE]
**Branch:** `feat/phase1-market-data-data-layer`

### Deliverables
- **Monorepo Structure:** Next.js 15 (App Router) + TypeScript + Tailwind + shadcn/ui (`apps/web`), shared domain/engine package (`packages/core`), and worker package (`apps/worker`) managed via npm workspaces.
- **State & Cache:** Drizzle ORM schema for Postgres (Neon/Supabase) covering `strategies`, `gate_passes`, `passports`, `trades`, `blocked_trades`, `shadow_calibrations`, and `fixtures`, plus Upstash Redis caching wrapper with graceful in-memory fallback for local dev/CI.
- **Server-Only Market Data Client (`packages/core/src/market-data/`):**
  - `GET /onchain/networks/solana/pools/{pool}/ohlcv/{timeframe}` (`15m`, `1h`, `1d`) — 60s Redis cache.
  - `GET /onchain/networks/solana/pools/{pool}` + `GET /simple/price` — cross-venue basis spread (`basis_bps`), 30s Redis cache.
  - `GET /onchain/networks/solana/pools/{pool}/trades` — swap dispersion & buy/sell imbalance, 60s Redis cache.
  - `GET /onchain/search/pools?query={ticker}&network=solana` — active xStocks pool discovery (hard-filtering out Ondo `*on` tokens), 15m Redis cache.
  - `GET /key` — credit budget guard polled every 10 minutes.
  - Hard guard: `MARKET_DATA_API_KEY` read strictly server-side; never call `/liquidity_events`.
- **Verified xStocks Registry & Deterministic Fixtures:**
  - Registry of all 8 verified primary pools (`NVDAx`, `CRCLx`, `TSLAx`, `QQQx`, `SPYx`, `METAx`, `COINx`, `MSTRx`) + 2 secondary (`AMZNx`, `AAPLx`) with exact Raydium CLMM pool addresses.
  - Committed reproducible `/fixtures/` JSONs for deterministic offline/CI testing and demo reliability.
- **Next.js API Routes:** `/api/pools`, `/api/pools/[address]/ohlcv`, `/api/pools/[address]/basis`, `/api/health/market-data`.

### Exit Gate
- Unit + integration tests pass for Market Data client, basis math, Ondo `*on` exclusion, and cache TTLs.
- Zero `MARKET_DATA_API_KEY` references in client bundles.
- Green CI (`clean`, `build`, `typecheck`, `test`).

---

## Phase 2 — Static Pine Risk Linter, OpenPineScript Engine & Terminal Chart UI (Day 2 · Dec 10) [COMPLETE]
**Branch:** `feat/phase2-pine-engine-and-charts`

### Deliverables
- **Module 1 — Static Pine Script Risk Linter (`packages/core/src/linter/`):**
  - `LOOKAHEAD_BIAS` (`ERROR` — blocks live gate): detects `barmerge.lookahead_on` in `request.security()`.
  - `REPAINTING_SECURITY` (`WARN`): flags `request.security()` without `[1]` offset or `barstate.isconfirmed`.
  - `INTRABAR_MISMATCH` (`WARN`): flags `calc_on_every_tick=true`.
  - `UNBOUNDED_RISK` (`WARN`): flags `strategy.entry()` without `strategy.exit(..., stop=...)` or `strategy.close()`.
- **OpenPineScript Execution Wrapper (`packages/core/src/pine/`):**
  - Transpiles and runs Pine Script v1–v6 deterministically inside both a Browser Web Worker (instant replay) and Node.js (headless 24/7 worker).
  - Built-in strategy presets (including the demo's naive Nasdaq EMA Cross and flawed lookahead example).
- **Temper Terminal UI (`apps/web`):**
  - Code editor with inline linter diagnostics (`ERROR` / `WARN` badges + line highlights).
  - TradingView Lightweight Charts candlestick view with Pine indicator overlays, buy/sell execution markers, shaded UTC weekend/after-hours regimes, and dedicated **Basis Spread (bps)** sub-pane.
  - Visible **"Solana Onchain Telemetry API"** attribution on charts and pool selectors.

### Exit Gate
- Unit tests verify all 4 static linter rules (including `LOOKAHEAD_BIAS` blocking) and deterministic Pine execution on fixture candles.
- Web Worker replay runs cleanly in browser without blocking UI thread.
- Green CI.

---

## Phase 3 — Real CLMM Depth Ladder & Dual-Window Solana Pre-Flight Gate (Day 3 · Dec 11) [COMPLETE]
**Branch:** `feat/phase3-clmm-depth-and-gate`

### Deliverables
- **Module 2 — Real CLMM Depth Curve & Auto-TWAP Sizer (`packages/core/src/clmm/`):**
  - Live parallel Jupiter Quote Ladder (`$100`, `$1,000`, `$5,000`, `$25,000`, `$50,000`) for `USDC ↔ xStock` pools, returning Price Impact vs. Order Size (`bps`).
  - Auto-TWAP slicing planner when order size exceeds `max_slippage_bps` (default `50 bps`).
  - Historical regime slippage model tagging every bar into **US Market Hours** (`14:30–21:00 UTC` Mon–Fri), **Extended Hours**, or **Weekend/Closed**, scaling empirical slippage by `(bar_volume / median_weekday_volume)`.
- **Module 4 — Dual-Window Pre-Flight Gate (`packages/core/src/gate/`):**
  - Deterministic **70% Dev / 30% Unseen Holdout** split with immutable `thresholds_fingerprint` (SHA-256 of threshold config).
  - Enforces all 7 criteria: `static_lint_errors == 0`, `min_trades_executed >= 1`, `max_drawdown_pct <= 15.0%`, `max_avg_slippage_drag_bps <= 75 bps`, `min_pool_liquidity_usd >= $250,000`, `max_weekend_loss_share <= 40%`, `max_basis_breach_rate <= 10%`.
  - **FAIL → Diagnose → Diff → Re-Test:** Generates exact Market Data volume/weekend loss diagnosis + reviewable 3-line Pine Script session/volume filter diff (`in_us_session and volume > vol_floor`) and re-runs against the exact same unseen holdout window and unchanged thresholds fingerprint.
  - **PASS → Cryptographic Unlock:** Persists `GATE_PASS` (24h TTL) bound to `(script_sha256, pool_address, thresholds_fingerprint)`. Editing 1 character of `.pine` invalidates the pass.
- **UI Panels:** Live CLMM Depth Curve chart, Pre-Flight Gate Scorecard, 1-click Pine diff applicator, and locked/unlocked execution badge.

### Exit Gate
- Deterministic test proves naive EMA Cross **FAILS** holdout on fixture data, and after applying the 3-line session/volume diff with the **same thresholds fingerprint**, flips to **PASS** and mints a valid `GATE_PASS`.
- Test proves 1-char edit invalidates `GATE_PASS`.
- Green CI.

---

## Phase 4 — 24/7 Autonomous Execution Worker, Risk Firewall & Jupiter Mainnet (Day 4 · Dec 12) [COMPLETE]
**Branch:** `feat/phase4-worker-firewall-and-jupiter`

### Deliverables
- **Module 3 & 5 — 24/7 Execution Worker (`apps/worker`):**
  - Market Data WebSocket manager subscribing to `OnchainSimpleTokenPrice (G1)` and `OnchainTrade (G2)` for deployed xStocks pools.
  - Headless OpenPineScript closed-bar evaluator.
  - **Pre-Trade Risk Firewall:** Enforces unexpired `GATE_PASS` (matching `script_sha256`), live pool liquidity floor, `max_basis_bps` (`±75 bps` default), `max_slippage_bps` + Auto-TWAP, per-trade notional cap, allowlisted xStocks mints + USDC only, and daily loss kill-switch.
  - **Blocked-Trade Audit Log:** Persists every blocked signal with exact reason and saved basis/slippage metrics.
- **Solana Mainnet Execution (`packages/core/src/solana/`):**
  - Jupiter Swap API transaction builder + execution via dedicated scoped Policy Wallet (`Auto` mode) and `@solana/wallet-adapter` (`Ask` mode).
  - Solana Memo Program receipt attachment (`app: "temper"`, `v: 1`, `pool`, `script_sha256`, `gate_pass_id`, `thresholds_fp`, `signal_px`, `sim_px`, `jup_px`, `drag_bps`, `basis_bps`, `mode`) verifiable on Solscan.

### Exit Gate
- Unit tests verify Risk Firewall blocks missing/expired/mismatched `GATE_PASS`, high basis (`+140 bps`), low liquidity, daily kill-switch breach, and non-allowlisted mints.
- Memo receipt serializer/parser tested and verified under Solana Memo byte limits.
- Live mainnet smoke test: `$2 USDC → NVDAx` swap executed with verifiable Solscan Memo receipt (performed by operator with funded scoped wallet).
- Green CI.

---

## Phase 5 — Shadow Mode Calibration, Strategy Passports, Blinks & Webhook Intake (Day 5 · Dec 13) [COMPLETE]
**Branch:** `feat/phase5-shadow-passports-blinks`

### Deliverables
- **Parallel Shadow Mode & 3-Way Reality Check:**
  - Mirrors every live Jupiter swap against the paper CLMM simulator.
  - Computes `Pine Bar-Close Price` vs. `Simulated CLMM Fill` vs. `Actual Jupiter Fill` (`avg_price_diff_bps`, `executed_qty_diff`, `status_match`) and generates automatic calibration hints.
- **Strategy Passports (`/passport/[id]`):**
  - Public, shareable page showing `.pine` SHA-256, Market Data candle window hash, Holdout Gate scorecard, Solscan Memo receipt links, **Enforced-by-Code vs. Measured** Honesty Table, and **"Solana Onchain Telemetry API"** attribution.
- **Solana Actions / Blinks (`/api/actions/mirror/[passportId]`):**
  - Spec-compliant Solana Action endpoint (`GET` metadata + `POST` unsigned Jupiter swap transaction + Memo receipt) for 1-tap mirroring / non-custodial approval.
- **TradingView Webhook & Auditor Simulator:**
  - `POST /api/webhook/tv` endpoint + 1-click TradingView `alert_message` generator.
  - **"Simulate Live Bar / Alert"** button in UI so auditors can trigger both a Firewall BLOCK and a clean execution without a paid TradingView account.

### Exit Gate
- Tests verify 3-way `bps` divergence math, calibration hint generation, Solana Actions CORS/schema compliance, and webhook signature/payload validation.
- Green CI.

---

## Phase 6 — Deployment, Hardening, Visual Polish & Auditor-Proof README (Day 6 · Dec 14) [COMPLETE]
**Branch:** `feat/phase6-hardening-and-docs`

### Deliverables
- Production deployment kit for `apps/web` + `apps/worker` side-by-side on AWS Lightsail (`pm2` + Caddy HTTPS for `temper.incepture.dev`).
- Fresh `git clone` setup test from scratch.
- Full secret audit (`git log -p` verified zero leaked API keys or private keys).
- Complete auditor-proof `README.md` containing:
  - Runnable setup steps
  - **"How Market Data API is used"**
  - **"How Solana is used"**
  - **Enforced-by-Code vs. Measured** Honesty Table
  - 2–4 crisp screenshots/GIFs
  - Market Data attribution audit across all UI surfaces.

### Exit Gate
- Live URLs healthy, zero console errors, zero leaked keys, all release-blocker checklist items checked off.
- Green CI.

---

## Phase 7 — 3-Minute Demo Video & Final Release (Day 7 · Dec 15)
**Deliverables:**
- Record tight <=3-minute demo video following Section 6 of `temper_product_blueprint.md` (including live mainnet execution + Solscan Memo proof).
- Verify all public links (live app, GitHub repo, demo video, Solscan receipts) open cleanly without auth walls.
- Submit to **Solana xStocks Trading & Risk Engine** before **Dec 15, 2026 23:59 UTC**.
