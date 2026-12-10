# Temper — Phase 7 Demo Video Script (Target: 2:40 / Max 3:00)

**URL:** `https://temper.incepture.dev`  
**Resolution:** 1440×900 (or 1920×1080 at 125% browser zoom), Dark Mode, clean browser profile, Phantom/Solflare wallet funded with ~0.01 SOL for the live Memo anchor.  
**Pre-Recording Checklist:**
- Confirm `https://temper.incepture.dev/api/health` returns `"webhookMode": "LIVE_TRADINGVIEW"` and live telemetry.
- Open `/app` with `NVDAx / USDC` on `1h` and `Nasdaq EMA Cross (Naive 24/7)` selected.
- Have a second tab ready on `/passport/nvda-us-session-v1`.

---

## Shot-by-Shot Script

### 0:00 – 0:20 | The Problem (Landing `/`)
- **Visual:** Start on `https://temper.incepture.dev`, pause 3 seconds on the hero (`Stress-test Pine Script before Solana capital moves`), then click **Open Terminal**.
- **Voiceover:**
  > "TradingView backtests assume continuous markets, zero slippage, and zero basis spread. On 24/7 Solana tokenized equities—xStocks—those assumptions break the moment US markets close on Friday. Thin weekend liquidity and wide basis spreads quietly turn winning Pine scripts into live losses. Temper stress-tests any Pine script against real Solana pool history and locks passing strategies behind a deterministic on-chain Risk Firewall."

### 0:20 – 0:55 | Flagship Story: Naive 24/7 Fails 70/30 Holdout (`/app`)
- **Visual:** Show `NVDAx / USDC` (`1h`, 500 bars ≈ 21 days) with `Nasdaq EMA Cross (Naive 24/7)` running in the off-thread OpenPineScript Web Worker (<250ms). Point out the live `NVDAx Basis` KPI card (Pyth Hermes US equity oracle vs. Raydium pool mid-price). Click **Run Pre-Flight Gate**.
- **Voiceover:**
  > "Here's a naive 24/7 EMA crossover on live NVDAx 1-hour bars—500 bars covering three full weekends. OpenPineScript runs off-thread in a Web Worker right in the browser. When we run the 7-Point Pre-Flight Gate, Temper splits the data into 70% training and 30% unseen holdout with an immutable SHA-256 thresholds fingerprint. The naive script fails the holdout gate on weekend loss share and slippage drag—and Temper refuses to unlock live execution."

### 0:55 – 1:25 | 1-Click Session Guard Patch → 7/7 `GATE_PASS` (`/app`)
- **Visual:** Click **Apply 3-Line US Session & Volume Guard & Retest** inside the Pre-Flight Gate panel. Watch the editor update, the Web Worker re-run, and the verdict flip to **7/7 `GATE_PASS`** with the exact same `thresholds_fingerprint`.
- **Voiceover:**
  > "Instead of guessing, Temper generates a deterministic 3-line US session and volume filter. One click patches the Pine script, re-runs the exact same unseen holdout window with the same locked thresholds fingerprint, and flips the strategy to a 7-out-of-7 GATE_PASS—minting a 24-hour pass cryptographically bound to this exact script's SHA-256."

### 1:25 – 1:55 | Onchain Solana Pool Search + Live Jupiter Depth (`/app`)
- **Visual:** Click the **Liquid Glass Search** bar (`Search Any Solana Pool`), type `SOL` (or `BONK`), select the top liquid Solana pool, watch the chart + reactive Basis KPI update instantly with full sub-penny precision, then click the **CLMM Depth & TWAP** tab to show the live 5-tier Jupiter Swap V1 quote ladder (`$100` → `$50K`) and Auto-TWAP slicing.
- **Voiceover:**
  > "Temper isn't limited to our 10 verified xStocks pools. Using our Liquid Glass Search, you can query any onchain Solana pool—or paste any pool address—and test a Pine script against real on-chain candles, including sub-penny tokens like BONK. Under CLMM Depth & TWAP, Temper hits Jupiter Swap V1 live across five order sizes and automatically plans TWAP slices whenever price impact exceeds 50 bps."

### 1:55 – 2:25 | Real Onchain Solana Receipt & Blink (`/passport/nvda-us-session-v1`)
- **Visual:** Switch to `/passport/nvda-us-session-v1`. Scroll briefly past the 7-Point Scorecard and SHA-256 hashes, then click **Anchor Gate Pass Memo on Solana** → approve the real serialized `VersionedTransaction` in Phantom → click the resulting **Solscan** link showing the SPL Memo v2 payload on-chain. Briefly point to **Open in Dial.to Blink**.
- **Voiceover:**
  > "Passing strategies mint a public Strategy Passport with the script hash, candle window hash, and holdout scorecard. With zero custom Anchor contracts, traders can anchor that Gate Pass directly onto Solana mainnet via a real serialized VersionedTransaction carrying an SPL Memo v2 receipt—verifiable right here on Solscan—or share it as a non-custodial Solana Blink."

### 2:25 – 2:45 | Live TradingView Webhook + Risk Firewall Close (`/app`)
- **Visual:** Return to `/app` → **Shadow & Webhook** tab. Click **Simulate +140 bps Breach** to show the Risk Firewall hard-blocking the trade (`BASIS_SPREAD_BREACH`) and logging it to the audit trail. End on the clean terminal view.
- **Voiceover:**
  > "Finally, TradingView Premium alerts stream straight into our live webhook feed, where the Risk Firewall enforces the ±75 bps basis cap, $250K liquidity floor, and allowlisted mints before any quote routes. If basis blows out to 140 bps, the trade is hard-blocked automatically. Try it live with zero setup at temper.incepture.dev."
