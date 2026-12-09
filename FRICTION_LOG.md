# FRICTION_LOG.md — Bugs, Wrong Assumptions & Verified Fixes

Log every bug, wrong assumption, API quirk, tooling snag, or CI failure here along with its root cause and verified fix so no agent repeats the same mistake.

---

## Entry Template
```markdown
### [FL-XXX] Short Title (YYYY-MM-DD)
- **Area:** (CoinGecko API / Solana / Pine Engine / CI / WSL / Sandbox)
- **Symptom:** What went wrong or failed.
- **Wrong Assumption / Root Cause:** Why it happened.
- **Fix:** Exact change that resolved it.
- **Prevention:** Guardrail or test added so it cannot recur.
```

---

## Logged Friction Items

### [FL-001] CoinGecko `/liquidity_events` returns HTTP 400 on Raydium CLMM (2026-12-08)
- **Area:** CoinGecko Onchain API
- **Symptom:** Calling `/onchain/networks/solana/pools/{pool}/liquidity_events` on xStocks Raydium CLMM pools fails with HTTP 400.
- **Wrong Assumption / Root Cause:** Assumed `/liquidity_events` worked across all Solana DEXs. CoinGecko currently supports `/liquidity_events` only for `PumpSwap` and `Meteora DAMM v2`, not Raydium CLMM or Orca.
- **Fix:** Never call `/liquidity_events`. Model CLMM depth using live parallel Jupiter Quote Ladders (`$100` → `$50K`) combined with CoinGecko OHLCV, pool metadata, and `/trades`.
- **Prevention:** Codified as a hard rule in `AGENTS.md` (Rule 5) and `BUILD_PLAN.md`.

### [FL-002] Ondo Tokenized Stocks (`*on`) Have Near-Zero Solana AMM Liquidity (2026-12-08)
- **Area:** CoinGecko Data / Pool Discovery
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
