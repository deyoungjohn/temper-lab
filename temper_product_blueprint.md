# Temper — Crown-Contender Product Blueprint

**Tagline:** *"Stress-test any TradingView Pine Script on real Solana tokenized-stock liquidity — then run it 24/7 with autonomous risk gates, CLMM depth sizing, and verifiable onchain fill receipts."*

**Event:** [Long Tail: a CoinGecko API Hackathon on Solana](https://superteam.fun/earn/hackathon/long-tail/) (Superteam Earn × CoinGecko API)

**Target Track:** [Trading & Financial Markets with CoinGecko Data](https://superteam.fun/earn/listing/long-tail-trading-and-financial-markets-with-coingecko-data/) *(100% single-project focus for the final 7-day sprint)*

**Build Window:** Dec 9 – Dec 15, 2026 (Submissions close Dec 15, 23:59 UTC · Results Dec 22, 2026)

**API Tier Included:** Complimentary CoinGecko **Analyst Plan** (500,000 monthly calls, 500 RPM, 10 concurrent WebSockets, 100 subscriptions/channel, REST + WS) free through Dec 31, 2026

**Solana Mainnet Execution:** 100% **mainnet-ready with zero custom Anchor program required** (`@solana/wallet-adapter`, dedicated policy-bounded autonomous execution wallet, Jupiter Swap & Quote API, Solana Actions/Blinks, and Solana Memo Program for immutable execution receipts)

---

## 1. Thesis: Why Temper Wins 1st Place in Trading & Financial Markets

The hackathon's overarching thesis is *"From Bitcoin to tokenized stocks: build on Solana with data that covers the long tail,"* and the Trading track's tie-breaking question is:
> *"Are the numbers right, and is the risk handled? ... The numbers must be right and the risk visible. You don't need to show profits."*

Most hackathon trading entries fail one of three ways: they build a toy backtester that never touches real Solana liquidity, they build a dumb "TradingView webhook → Jupiter swap" relay where CoinGecko isn't load-bearing, or they skip real risk math and blow up during weekend/after-hours AMM chop.

**Temper** is a full-stack **Pine Script Execution, CLMM Liquidity Modeling & Autonomous Trading Engine** for 24/7 Solana tokenized equities (`xStocks`):
1. **Zero-rewrite Pine Script runtime + static forensics linter:** Traders paste raw Pine Script v1–v6 (no Rust/TypeScript rewrite, no paid TradingView account required). Temper statically audits the script for lookahead/repainting bugs, then executes the exact same transpiled JS via [OpenPineScript](https://github.com/be-thomas/OpenPineScript) in both the browser Web Worker (replay) and the persistent execution worker (live 24/7 trading).
2. **Real Raydium CLMM depth & cross-venue basis math:** Instead of naive `size / TVL` estimates, Temper probes live **Jupiter Quote ladders** (`$100` → `$50K`) alongside **CoinGecko Solana OHLCV, trades, and global spot reference prices** to construct the true CLMM slippage curve, measure live **Solana-vs-Global basis spread (bps)**, and auto-TWAP or throttle orders during weekend/after-hours drift.
3. **Uncompromising Pre-Flight Gate + Live Shadow Calibration** *(core patterns adapted from MIT-licensed [Dress Rehearsal](https://github.com/bilgin-kocak/dress-rehearsal))*: Every strategy must pass a deterministic **70% Dev / 30% Unseen Holdout Gate** with a locked thresholds fingerprint before live capital unlocks. Once live, **Shadow Mode** paper-runs every signal in parallel against real Jupiter fills to measure exact `bps` execution drag and print calibration adjustments.
4. **Verifiable Strategy Passports + 1-Tap Solana Blinks:** Every passed strategy mints a shareable Passport (`.pine` SHA-256 + CoinGecko candle window hash + Holdout Gate pass + Solscan Memo receipts) that any trader or judge can audit or mirror via a Solana Blink.

## 2. System Architecture

```mermaid
flowchart LR
  U["Trader (Phantom / Solflare / Backpack)"] -->|Paste .pine or Pick Preset| FE["Temper Terminal (Next.js 15)"]
  FE --> LINT["Static Pine Risk Linter (Lookahead / Repainting / Stops)"]
  LINT --> WW["OpenPineScript Engine (Browser Web Worker)"]

  FE --> API["Next.js API Routes (Server-Only CG Key)"]
  API --> CG_REST["CoinGecko REST: xStocks OHLCV, Pool Meta, Trades, Global Spot Ref"]
  API --> JUP_Q["Jupiter Quote Ladder ($100 -> $50K CLMM Depth Curve)"]
  API --> DB[("Postgres + Upstash Redis")]

  CG_REST -->|"70% Dev / 30% Unseen Holdout"| WW
  WW -->|"Pool-Adjusted Fills"| GATE["Solana Pre-Flight Gate (SHA-256 Locked, 24h TTL)"]
  GATE -->|"FAIL: Regime Diagnosis + Pine Diff"| FE
  GATE -->|"PASS: GATE_PASS + Strategy Passport"| DB

  subgraph WORKER["24/7 Temper Execution Worker (Fly.io / Railway)"]
    WS["CoinGecko WS Manager: G1 Price/Reserve + G2 Live Trades"]
    RUN["Headless OpenPineScript Bar Evaluator"]
    FW["Pre-Trade Risk Firewall: Gate, Basis Cap, CLMM Auto-TWAP, Daily Kill-Switch"]
    SHAD["Parallel Shadow Engine & bps Divergence Calibrator"]
  end

  WS --> RUN
  TV["Optional: TradingView Webhook / Judge Live-Bar Simulator"] --> FW
  RUN --> FW
  DB <--> WORKER

  FW -->|"Blocked (Spread/Liq/Kill-Switch)"| DB
  FW -->|"Auto Mode (Scoped Policy Wallet)"| JUP_EX["Jupiter Swap API -> Solana Mainnet"]
  FW -->|"Ask Mode (Non-Custodial)"| BLINK["1-Tap Solana Blink / Wallet Approval"]

  JUP_EX --> SOL["Solana Mainnet + Verifiable Memo Receipt"]
  BLINK --> SOL
  SOL --> SHAD
  SHAD --> FE
```

### Production Tech Stack

| Layer | Choice | Why |
| --- | --- | --- |
| **Web Terminal & API** | Next.js 15 (App Router) + Tailwind + shadcn/ui | Single TypeScript monorepo for editor, charts, Passport pages, and Blink endpoints |
| **Pine Script Engine** | [OpenPineScript](https://github.com/be-thomas/OpenPineScript) (Web Worker + Node.js) | Runs identical Pine v1–v6 transpiled JS in both instant browser replay and 24/7 headless live worker |
| **Static Risk Linter** | Custom TypeScript Pine AST/regex auditor | Catches `lookahead_on`, `request.security()` repainting, `calc_on_every_tick`, and missing stops pre-run |
| **Charts** | TradingView Lightweight Charts | Candlestick + Pine indicator overlays + buy/sell markers + weekend-regime shading + live basis-spread pane |
| **24/7 Execution Worker** | Persistent Node/TypeScript service (Fly.io / Railway) | Holds CoinGecko WebSockets open, evaluates closed bars 24/7, enforces kill-switches, runs Shadow Mode |
| **Solana Execution** | `@solana/wallet-adapter` + Scoped Policy Wallet + Jupiter Swap/Quote API | Supports both 1-tap non-custodial approvals/Blinks and true 24/7 autonomous policy-bounded execution |
| **Receipts & Verification** | Solana Memo Program (Mainnet) | Sub-cent immutable audit log linking Solscan tx signature to `.pine` SHA-256, `gate_pass_id`, and `drag_bps` |
| **State & Cache** | Neon/Supabase Postgres (Drizzle ORM) + Upstash Redis | Protects 500k CoinGecko credit budget; stores fixtures, Passports, gate passes, trades, and shadow divergences |

## 3. Live-Verified Solana Tokenized Stock Universe & CoinGecko API Map

> **Hard API Constraints (live-verified Dec 8, 2026 on GeckoTerminal / CoinGecko Onchain API):**
> 1. **Default Universe = Backed/Kraken `xStocks` (`*x / USDC` on Raydium CLMM).** Live queries confirmed multi-million-dollar liquidity and **100/100 active, non-zero-volume hourly OHLCV candles** on `NVDAx/USDC` and `CRCLx/USDC`.
> 2. **Exclude Ondo tokenized stocks (`*on`) from AMM OHLCV.** Ondo relies on brokerage mint/redeem rather than deep Solana AMMs (`NVDAon/USDC` shows \$0 liquidity/volume; `SPYon/SPYx` sits at \$12.8K liquidity / \$107 daily volume).
> 3. **Never call `/liquidity_events` on these pools.** CoinGecko's `/liquidity_events` supports only `PumpSwap` and `Meteora DAMM v2` on Solana and returns **HTTP 400** on Raydium CLMM and Orca.
> 4. **Security & Attribution:** Keep `CG_PRO_API_KEY` strictly server-side (never `NEXT_PUBLIC_*`), poll `/key` every 10 minutes, and display **"Data by CoinGecko API"** wherever data appears.

### Verified Live xStocks Pools (Dec 8, 2026 Snapshot)

| Ticker | Primary Pool (DEX) | Pool Address | Liquidity | 24h Volume |
| --- | --- | --- | --- | --- |
| **NVDAx** | `NVDAx / USDC` (Raydium CLMM) | `49iMatQtoyabsYAQc8GafVq6aeBFVDxSRH44oiatyyw6` | \$2.31M | \$3.13M |
| **CRCLx** | `CRCLx / USDC` (Raydium CLMM) | `GYqHjuDzTiw7i52Xv1qohDE6eJr6eSZpsrBVikGZyaFV` | \$2.40M | \$1.83M |
| **TSLAx** | `TSLAx / USDC` (Raydium CLMM) | `8aDaBQkTrS6HVMjyc6EZebgdiaXhLYGriDWKWWp1NpFF` | \$1.88M | \$1.97M |
| **QQQx** | `QQQx / USDC` (Raydium CLMM) | `GMjGLWzvK75LPetrgAmdeXnvxc4fUuQPwJxeQqTDU1aG` | \$2.30M | \$490K |
| **SPYx** | `SPYx / USDC` (Raydium CLMM) | `6truu3rZuiB9rKQg4VYC3Dt3QwV7DgwGqXrYUcrvnDDE` | \$1.94M | \$344K |
| **METAx** | `METAx / USDC` (Raydium CLMM) | `3L7KbPVaAQA4UTecaGQYsm6UCq5F3sZM9zAYkxqYt63j` | \$952K | \$593K |
| **COINx** | `COINx / USDC` (Raydium CLMM) | `w7SGmPeXoMCsjvXqgsAmUn56uypyDsjAtsxeVkaiqxa` | \$789K | \$103K |
| **MSTRx** | `MSTRx / SOL` (Raydium CLMM) | `2ngTuP7xA581dqX9uJkGRqxmKuehY3k4SDfPebeoRG2J` | \$742K | \$257K |

*(Secondary tickers: `AMZNx / USDC` at \$412K liq / \$137K vol; `AAPLx / USDC` at \$296K liq / \$124K vol.)*

### CoinGecko API Integration Map (100% Load-Bearing)

| Subsystem | CoinGecko Endpoint / Channel | Key Fields Used | Caching / Credit Budget |
| --- | --- | --- | --- |
| **Pine Script OHLCV Engine** | `GET /onchain/networks/solana/pools/{pool}/ohlcv/{timeframe}` | `ohlcv_list` (`[ts, o, h, l, c, vol]`) across `15m`, `1h`, `1d` | 60s Redis cache; committed fixtures in `/fixtures/` for deterministic demo |
| **Live 24/7 Bar & Reserve Stream** | WS `OnchainSimpleTokenPrice (G1)` & `OnchainTrade (G2)` | Live price, pool reserve `r`, live trade volume & timestamps | Active worker subscribes only to deployed xStocks pools (0.1 credit/msg) |
| **Cross-Venue Basis Spread** | `GET /onchain/networks/solana/pools/{pool}` + `GET /simple/price` (or `/coins/{id}/tickers`) | Solana pool `base_token_price_usd` vs. global/CEX reference price (`basis_bps`) | 30s Redis cache |
| **Historical Trade Dispersion** | `GET /onchain/networks/solana/pools/{pool}/trades` | Swap sizes, buy/sell imbalance, intra-bar spread calibration | 60s Redis cache |
| **Pool Discovery & Health** | `GET /onchain/search/pools?query={ticker}&network=solana` | Ranks active USDC/SOL pools by `reserve_in_usd` and `volume_usd.h24` | 15m Redis cache |
| **Credit Budget Guard** | `GET /key` | Tracks monthly Analyst Plan call usage & remaining quota | 10m background poll |

## 4. Deep Engineering Modules (No Happy-Path Shortcuts)

### Module 1 — Static Pine Script Risk Linter (Pre-Flight Code Audit)
Before any `.pine` script executes on candles, Temper scans the source and surfaces inline editor diagnostics with severity (`ERROR` blocks live gate; `WARN` annotates Passport):
- **`LOOKAHEAD_BIAS` (ERROR):** Detects `barmerge.lookahead_on` inside `request.security()`, which leaks future bar closes into historical backtests.
- **`REPAINTING_SECURITY` (WARN):** Flags `request.security()` calls without explicit `[1]` offset or `barstate.isconfirmed` guard.
- **`INTRABAR_MISMATCH` (WARN):** Flags `calc_on_every_tick=true` (behaves differently on historical OHLCV vs. live WebSocket ticks).
- **`UNBOUNDED_RISK` (WARN):** Flags `strategy.entry()` with no corresponding `strategy.exit(..., stop=...)` or `strategy.close()` condition.

### Module 2 — Real CLMM Depth Curve & Auto-TWAP Sizer
To ensure *"the numbers are right"* on concentrated-liquidity pools:
1. **Live Quote Ladder:** Before sizing or executing a live order, Temper fetches parallel Jupiter quotes at `\$100`, `\$1,000`, `\$5,000`, `\$25,000`, and `\$50,000` for the target xStocks pool (`USDC ↔ NVDAx`) and plots the live **Price Impact vs. Order Size (bps)** curve.
2. **Auto-TWAP Slicing:** If the trader's Pine Script order size exceeds the max single-clip depth allowed by `max_slippage_bps` (default `50 bps`), the Execution Firewall automatically splits the order into `N` time-sliced clips (e.g., 30s intervals) or caps size—never slamming a thin CLMM tick in one swap.
3. **Historical Regime Slippage Model:** For Dev/Holdout replay, each historical bar is tagged by UTC timestamp into **US Market Hours** (`14:30–21:00 UTC` Mon–Fri), **Extended Hours**, or **Weekend/Closed**. Simulated fills apply Raydium CLMM fee + empirical slippage scaled by `(bar_volume / median_weekday_volume)` so weekend thin-book drag is realistically penalized.

### Module 3 — Cross-Venue Basis & Weekend Drift Firewall
- Computes live `basis_bps = ((solana_pool_price - global_ref_price) / global_ref_price) * 10000` from CoinGecko Onchain + Spot endpoints.
- Renders a dedicated **Basis Spread (bps)** sub-chart beneath the main TradingView Lightweight Chart with shaded weekend zones.
- Enforces hard `max_basis_bps` (default `±75 bps`) in the Pre-Trade Firewall: if a Pine buy signal fires while `NVDAx/USDC` is trading `+140 bps` rich on a Sunday night, Temper **blocks the buy** and records the exact saved basis in the **Blocked-Trade Audit Log**.

### Module 4 — Dual-Window Solana Pre-Flight Gate (`GATE_PASS`)
Every strategy runs across a **70% Dev Window** and a **30% Unseen Holdout Window** with an immutable **Thresholds Fingerprint** (`SHA-256` of the threshold config):

| Criterion | Default Threshold | Enforced On | Purpose |
| --- | --- | --- | --- |
| `static_lint_errors` | `== 0` | Source | Blocks lookahead-cheating scripts from ever unlocking live execution |
| `min_trades_executed` | `>= 1` | Dev & Holdout | Prevents dead/no-op scripts from passing by doing nothing |
| `max_drawdown_pct` | `<= 15.0%` | Holdout | Enforces capital survival on unseen Solana candles |
| `max_avg_slippage_drag_bps` | `<= 75 bps` | Holdout | Catches over-trading strategies eaten alive by CLMM fees & impact |
| `min_pool_liquidity_usd` | `>= $250,000` | Live Pool | Refuses thin/dead tokenized-stock pools |
| `max_weekend_loss_share` | `<= 40%` | Holdout | Flags Nasdaq-tuned scripts bleeding during Sat–Sun Solana chop |
| `max_basis_breach_rate` | `<= 10%` | Holdout | Flags entries concentrated during severe off-hours price drift |

- **FAIL → Diagnose → Diff → Re-Test:** On failure, Temper explains *why* using exact CoinGecko metrics (e.g., *"64% of losses occurred Sat–Sun UTC when NVDAx/USDC hourly volume fell 76% below weekday median"*) and offers a reviewable **3-line Pine Script diff** (`in_us_session and volume > vol_floor`) to apply and re-test against the **exact same unseen holdout window** and **unchanged thresholds fingerprint**.
- **PASS → Cryptographic Unlock:** Writes a `GATE_PASS` record (24h TTL) bound to `(script_sha256, pool_address, thresholds_fingerprint)`. Editing 1 character of the `.pine` script invalidates the pass instantly.

### Module 5 — 24/7 Autonomous Worker, Shadow Mode & Solscan Memo Receipts
- **Autonomous Policy Wallet (`Auto` Mode):** Users fund a dedicated, isolated Solana execution keypair (e.g., `\$20–\$50` USDC — never their main wallet) governed by hard worker-enforced limits:
  - Allowlisted xStocks mints + USDC only (cannot transfer out to arbitrary addresses).
  - Hard per-trade notional cap, daily loss kill-switch (auto-pauses strategy if realized+unrealized daily drawdown breaches cap), and mandatory unexpired `GATE_PASS`.
- **Non-Custodial Mode (`Ask` / Blink / Webhook):** Sends a 1-tap Solana Blink or in-app Phantom approval card, and exposes a personal `POST /api/webhook/tv` endpoint + 1-click TradingView `alert_message` generator + a **"Simulate Live Bar / Alert"** button for judges without a paid TradingView plan.
- **Parallel Shadow Mode & Calibration:** Every live mainnet Jupiter swap is mirrored against the paper simulator to compute:
  - **3-Way Execution Reality Check:** `Pine Bar-Close Price` vs. `Simulated CLMM Fill` vs. `Actual Jupiter Fill` (`avg_price_diff_bps`, `executed_qty_diff`, `status_match`).
  - **Automatic Calibration Hint:** Prints exact simulator drift (e.g., *"Simulated fills beat live Jupiter fills by 6.2 bps on average across 4 swaps — raise off-hours spread multiplier to 1.35x"*).
- **Onchain Memo Receipt (Solana Mainnet):**
```json
{
  "app": "temper",
  "v": 1,
  "pool": "NVDAx/USDC",
  "script_sha256": "9f3c...a1b2",
  "gate_pass_id": "gp_20261214_01",
  "thresholds_fp": "fc9e...06af",
  "signal_px": 128.69,
  "sim_px": 128.76,
  "jup_px": 128.81,
  "drag_bps": 9.3,
  "basis_bps": 14.2,
  "mode": "AUTO"
}
```

### Module 6 — Enforced-by-Code vs. Measured Honesty Table *(Ship in README & UI)*

| Control | How It Works | Enforced By |
| --- | --- | --- |
| Static `LOOKAHEAD_BIAS` block | Pre-Flight Gate rejects scripts with `lookahead_on` | Code (always) |
| Valid `GATE_PASS` bound to `.pine` SHA-256 (24h TTL) | Worker & `/api/swap/build` refuse execution on missing/expired/mismatched pass | Code (always) |
| Pool liquidity floor, max notional, daily kill-switch | Checked live against CoinGecko reserves & ledger before building Jupiter tx | Code (always) |
| Basis spread cap (`max_basis_bps`) & `slippageBps` + Auto-TWAP | Refuses or splits tx when live Jupiter/CoinGecko drift exceeds cap; logs to Blocked Audit Log | Code (always) |
| Dev vs. Unseen Holdout split + locked thresholds fingerprint | Prevents curve-fitting or moving pass criteria after inspection | Code (always) |
| 3-Way Execution Reality Check & Shadow calibration (`bps`) | Measures Pine bar-close vs. CLMM sim vs. live Jupiter fill post-trade | Measured & logged |
| Future strategy profitability | Operational `PASS` proves risk & execution integrity, **not** future returns | Explicitly out of scope |

## 5. All-In 7-Day Sprint Plan (Dec 9 – Dec 15, 2026)

| Day | Focus | Definition of Done (Tested Daily) |
| --- | --- | --- |
| **Day 1 (Dec 9)** | Monorepo, CoinGecko Data Layer & Fixtures | Next.js 15 + Postgres/Drizzle + Redis; server-side CoinGecko client (`ohlcv`, `pools`, `trades`, `simple/price`, `/key`); 8 verified xStocks pools live + committed reproducible fixture JSONs; `.env.example` |
| **Day 2 (Dec 10)** | OpenPineScript Engine + Static Linter + Chart UI | `.pine` editor with Static Risk Linter (`LOOKAHEAD_BIAS` test passes); OpenPineScript running in Web Worker on live CoinGecko candles; Lightweight Charts with buy/sell markers, weekend shading, and Basis Spread sub-pane |
| **Day 3 (Dec 11)** | Real CLMM Depth Ladder + Dual-Window Pre-Flight Gate | Live Jupiter Quote Ladder (`$100`→`$50K` depth chart); regime-aware historical slippage model; 70/30 Dev/Holdout Gate with thresholds fingerprint; FAIL diagnosis + 1-click 3-line Pine diff → Holdout PASS flow |
| **Day 4 (Dec 12)** | 24/7 Autonomous Worker + Risk Firewall + Jupiter Mainnet | Fly.io/Railway persistent worker with CoinGecko WS (`G1`/`G2`), headless OpenPineScript evaluator, scoped Policy Wallet, Auto-TWAP, daily kill-switch, Blocked-Trade Audit Log, and live mainnet `$2` `NVDAx/USDC` swap + Solscan Memo receipt |
| **Day 5 (Dec 13)** | Shadow Mode Calibration + Strategy Passports + Solana Blink | Live 3-Way Reality Check (`bps` divergence table + calibration hint); shareable `/passport/[id]` page + 1-tap Solana Blink; TradingView webhook intake + 1-click **"Simulate Live Bar / Alert"** button |
| **Day 6 (Dec 14)** | Hardening, Visual Polish & Judge-Proof README | Deploy frontend (Vercel) + worker (Fly.io); test fresh `git clone` setup from scratch; verify zero leaked API keys (`git log -p`); complete README (**"How CoinGecko API is used"**, **"How Solana is used"**, Honesty Table, 4 crisp screenshots/GIFs, CoinGecko attribution audit) |
| **Day 7 (Dec 15)** | 3-Minute Demo Video & Submission | Record tight <=3-min demo (live mainnet execution + Solscan proof), verify all links open publicly, submit to **Trading & Financial Markets** before Dec 15, 23:59 UTC |

## 6. 3-Minute Demo Video Script (Built to Win)

1. **0:00–0:25 — The Problem:** *"Stock traders already write strategies in TradingView Pine Script, and tokenized stocks like NVDAx trade 24/7 on Solana. But Nasdaq scripts blow up on Solana weekend liquidity and basis drift. Temper audits, stress-tests, and autonomously executes any Pine Script on live CoinGecko Solana data."*
2. **0:25–0:55 — Static Audit & Real CLMM Depth:** Paste a flawed `.pine` script on `NVDAx / USDC` (`$2.31M` live CoinGecko liquidity). Show the **Static Linter** instantly catch a `lookahead_on` trap, and show the live **Jupiter Quote Ladder** (`$100`→`$50K` CLMM slippage curve) + live **Solana-vs-Global Basis Spread** chart.
3. **0:55–1:40 — The FAIL → Fix → Unseen Holdout PASS:** Run the 2-second **Pre-Flight Gate** on a naive Nasdaq EMA Cross. Show **FAIL** on the 30% unseen holdout (live execution stays hard-locked) with exact CoinGecko volume-drop diagnosis. Click **Apply 3-Line Session/Volume Filter Diff**, re-run with the **same thresholds fingerprint**, and watch it flip to **PASS** — minting a SHA-256 `GATE_PASS`.
4. **1:40–2:35 — Firewall Block, Live Autonomous Mainnet Swap & Shadow Reality Check:** First fire a simulated high-basis/oversized alert and show the **Risk Firewall BLOCK** it in the audit log. Then trigger a clean `$2 USDC → NVDAx` mainnet execution (showing both **Auto Policy Wallet** / **Solana Blink**), inspect the **3-Way Execution Reality Check** (`bps` drag + calibration hint), and click straight into the **Solscan Memo receipt**.
5. **2:35–3:00 — Strategy Passport & Close:** Open the shareable **Tempered Strategy Passport**, show the **Enforced-by-Code vs. Measured** panel and visible **"Data by CoinGecko API"** attribution, and close on the live URL + public GitHub repo.

## 7. Pre-Submission Disqualification Audit

- [ ] Entered **only** in **Trading & Financial Markets** (all code written Dec 1–15, 2026).
- [ ] Zero committed API keys or private keys (`.env.example` only; `git log -p` audited before submission).
- [ ] Zero fabricated results — every backtest metric, live swap, and Solscan Memo receipt is reproducible from the live CoinGecko API or committed `/fixtures/`.
- [ ] README includes runnable setup steps, **"How CoinGecko API is used"**, **"How Solana is used"**, **Enforced-by-Code vs. Measured** table, and 2–4 screenshots/GIFs.
- [ ] Visible **"Data by CoinGecko API"** attribution on every chart, table, and Strategy Passport.
- [ ] Live deployed URL + public <=3-minute demo video working without requiring a paid TradingView account.