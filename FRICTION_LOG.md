# FRICTION_LOG.md — Bugs, Wrong Assumptions & Verified Fixes

Log every bug, wrong assumption, API quirk, tooling snag, or CI failure here along with its root cause and verified fix so no agent repeats the same mistake.

---

## Entry Template
```markdown
### [FL-XXX] Short Title (YYYY-MM-DD)
- **Area:** (Market Data API / Solana / Pine Engine / CI / WSL / Sandbox)
- **Symptom:** What went wrong or failed.
- **Wrong Assumption / Root Cause:** Why it happened.
- **Fix:** Exact change that resolved it.
- **Prevention:** Guardrail or test added so it cannot recur.
```

---

## Logged Friction Items

### [FL-001] Market Data `/liquidity_events` returns HTTP 400 on Raydium CLMM (2026-12-08)
- **Area:** Onchain Market Data API
- **Symptom:** Calling `/onchain/networks/solana/pools/{pool}/liquidity_events` on xStocks Raydium CLMM pools fails with HTTP 400.
- **Wrong Assumption / Root Cause:** Assumed `/liquidity_events` worked across all Solana DEXs. Market Data currently supports `/liquidity_events` only for `PumpSwap` and `Meteora DAMM v2`, not Raydium CLMM or Orca.
- **Fix:** Never call `/liquidity_events`. Model CLMM depth using live parallel Jupiter Quote Ladders (`$100` → `$50K`) combined with Market Data OHLCV, pool metadata, and `/trades`.
- **Prevention:** Codified as a hard rule in `AGENTS.md` (Rule 5) and `BUILD_PLAN.md`.

### [FL-002] Ondo Tokenized Stocks (`*on`) Have Near-Zero Solana AMM Liquidity (2026-12-08)
- **Area:** Market Data Data / Pool Discovery
- **Symptom:** `NVDAon/USDC` shows `$0` liquidity/volume and `SPYon/SPYx` has `$12.8K` liquidity / `$107` daily volume, producing empty or dead OHLCV candles.
- **Wrong Assumption / Root Cause:** Assumed all tokenized stock tickers on Solana trade deeply on AMMs. Ondo `*on` relies on brokerage mint/redeem rather than deep Solana AMM pools.
- **Fix:** Default Temper's universe strictly to Backed/Kraken `xStocks` (`*x / USDC` and `MSTRx / SOL` on Raydium CLMM) and hard-exclude `*on` tickers from AMM pool discovery.
- **Prevention:** Codified in `AGENTS.md` and enforced via unit tests in Phase 1 pool discovery.

### [FL-003] Attached Empty GitHub Repo Downloaded as HTML Instead of Zipball (2026-12-08)
- **Area:** Sandbox / Repo Attachment
- **Symptom:** The attached `temper` file in `user_uploaded_files` was an HTML document (`<title>deyoungjohn/temper · GitHub</title>`) rather than a zip archive.
- **Wrong Assumption / Root Cause:** `deyoungjohn/temper` is a brand-new empty GitHub repository with 0 commits, so GitHub has no default branch archive to zip.
- **Fix:** Cloned `https://github.com/deyoungjohn/temper.git` directly via `git clone`, initialized `main`, and exported the initial bootstrap bundle as `main` (per `Cloud-Mode.md` Step A for empty repos).
- **Prevention:** Always inspect attached files with `file` and verify remote refs with `git ls-remote` before assuming archive format.

### [FL-004] Sandbox Missing `zip` CLI Binary (2026-12-08)
- **Area:** Cloud Sandbox Packaging
- **Symptom:** `which zip` exited non-zero; only `unzip` and `python3` are installed in the sandbox.
- **Wrong Assumption / Root Cause:** Assumed `zip` CLI was pre-installed alongside `unzip`.
- **Fix:** Use Python 3's built-in `zipfile` module (`ZIP_DEFLATED`) to wrap `.bundle` files into `.bundle.zip` archives.
- **Prevention:** Standardize `.bundle.zip` creation in sandbox using `python3 -m zipfile` or a short Python snippet.

### [FL-005] Sandbox `/working_dir` 388 MB Disk Limit (`ENOSPC` on `npm install`) (2026-12-09)
- **Area:** Cloud Sandbox / Node Tooling
- **Symptom:** Running `npm install` directly inside `/working_dir/c_249ca516999e5dbc/temper-lab/temper` failed with `ENOSPC` because `/dev/vdb` only has ~388 MB free, whereas `/` and `/tmp` have ~2.9–3.7 GB free.
- **Wrong Assumption / Root Cause:** Assumed `/working_dir` had enough free space for `node_modules` and npm cache. Symlinking `node_modules` inside `/working_dir` also failed during npm operations.
- **Fix:** Use `/tmp/temper-build` as the staging build/test directory (with `npm_config_cache=/tmp/.npm-cache`), syncing source files from `/working_dir/.../temper` into `/tmp/temper-build` before running `npm run clean && npm run build && npm run typecheck && npm test`. Keep `node_modules/` out of `/working_dir/.../temper`.
- **Prevention:** Standardize all sandbox `npm install`, `build`, `typecheck`, and `test` runs in `/tmp/temper-build` and never commit `node_modules/`.

### [FL-006] OpenPineScript `hour(time, "UTC")` and `dayofweek(time, "UTC")` Expect Millisecond Timestamps (2026-12-09)
- **Area:** Pine Engine / OpenPineScript
- **Symptom:** Passing Unix timestamps in seconds (`1796428800`) to `Session.runHistory(candles)` caused `hour(time, "UTC")` and `dayofweek(time, "UTC")` to evaluate against Jan 1970 (`h=19, dow=4`) instead of the actual 2026 UTC date/hour.
- **Wrong Assumption / Root Cause:** Assumed OpenPineScript `Candle.time` used Unix seconds like Lightweight Charts `UTCTimestamp`. OpenPineScript interprets `time` in Unix milliseconds (matching TradingView Pine Script).
- **Fix:** `runPineBacktest` in `packages/core/src/pine/runner.ts` converts second-based candle timestamps to milliseconds before `session.runHistory()` and normalizes returned trade/equity timestamps back to seconds.
- **Prevention:** Verified by `clmm-and-gate.test.ts` where `in_us_session` (`hour(time, "UTC") >= 15 and hour(time, "UTC") < 21`) accurately skips `WEEKEND_CLOSED` bars and trades `US_MARKET_HOURS`.

### [FL-007] `@solana/web3.js` `3.x` Node Engine & `rpc-websockets` `uuid` ESM Conflict on Node 18 (2026-12-09)
- **Area:** Solana / Node Tooling
- **Symptom:** Installing `@solana/web3.js@latest` (`3.2.1`) required Node `>= 20.18`, while `@solana/web3.js@1.95.8` pulled `rpc-websockets` with `uuid@11` which threw `ERR_REQUIRE_ESM` during Node 18 CJS test execution.
- **Wrong Assumption / Root Cause:** Assumed `@solana/web3.js` transitive `uuid` dependency would resolve to a CommonJS-compatible version in Node 18.
- **Fix:** Pinned `@solana/web3.js@1.95.8` in `packages/core/package.json` and added `"overrides": { "uuid": "8.3.2" }` in root `package.json` with regenerated `package-lock.json`.
- **Prevention:** Verified all `@temper/core` tests (`17/17`), `@temper/worker`, and `@temper/web` build/typecheck pass cleanly under Node 18 and CI Node 20.

### [FL-008] OpenPineScript Live Entry Positions Live in `sim.position`, Not `sim.trades` (2026-12-09)
- **Area:** Pine Engine / 24/7 Execution Worker
- **Symptom:** End-to-end testing of `HeadlessBarEvaluator` on the exact entry bar of a strategy returned `signalDetected: "NONE"` instead of `"BUY"`.
- **Wrong Assumption / Root Cause:** Assumed `session.runHistory()` appended open entries to `sim.trades` immediately. OpenPineScript only records closed round-trips in `sim.trades` and tracks newly opened positions in `sim.position` (`entryTime`, `size`, `avgPrice`).
- **Fix:** Exposed `openPosition` (normalized to Unix seconds) on `PineExecutionResult` in `packages/core/src/pine/runner.ts` and updated `HeadlessBarEvaluator.evaluateClosedBars()` in `apps/worker/src/evaluator.ts` to inspect `sim.openPosition` for live `BUY`/`SELL` entries alongside `sim.trades` for exits. Also added `HTTP 400` payload validation to `POST /api/firewall/check`.
- **Prevention:** Added regression test `runPineBacktest exposes live openPosition on entry bar before trade closes` in `packages/core/src/tests/firewall-and-solana.test.ts` and verified live HTTP + Worker E2E suite.

### [FL-009] Live Vercel Inspection: Short 100-Bar OHLCV Window, `NaN%` Win Rate, & CLMM Badge Overlap (2026-12-09)
- **Area:** Live Market Data API / Pine Engine / Web UI
- **Symptom:** Live cloud-browser inspection of `temper-puce.vercel.app` showed: (1) 30% Unseen Holdout had `0` closed trades on live `1h` data because only 100 bars (~4 days) were fetched; (2) `WIN RATE` displayed `NaN%` when `closedTrades === 0`; (3) the green `Single-shot OK` badge overlapped the `Cap (bps)` input in `ClmmDepthPanel`.
- **Wrong Assumption / Root Cause:** Fixture data had 240 bars (10 days), while `MarketDataClient.getPoolOhlcv()` hardcoded `limit=100`; OpenPineScript returns `percentProfitable: NaN` for 0 closed trades; `ClmmDepthPanel` used a tight 2-column grid for 4 inline controls + status badge.
- **Fix:** Increased live OHLCV `limit` from `100` to `500` (~21 days on `1h`), sanitized all numeric performance metrics with `Number.isFinite()` in `packages/core/src/pine/runner.ts`, and refactored `ClmmDepthPanel` controls to a stacked `flex-col` layout.
- **Prevention:** Added regression test verifying 0-trade scripts emit finite numeric metrics (`0`, never `NaN`) in `firewall-and-solana.test.ts`.
