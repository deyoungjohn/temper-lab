# ORCHESTRATOR.md — Architectural Decision Records (ADRs)

This file tracks high-level architectural decisions for **Temper** made by the Orchestrator.

---

## ADR-001: Two-Repository Cloud-Mode Architecture
- **Date:** 2026-12-08
- **Status:** Accepted
- **Decision:** Separate internal governance/docs (`deyoungjohn/temper-lab`) from public production code (`deyoungjohn/temper`). Nest `temper/` inside `temper-lab/` locally (excluded via `.git/info/exclude`) and keep all temporary PR worktrees under `temper-lab/worktrees/`.
- **Rationale:** Prevents internal agent prompts, memory logs, handoffs, and git bundles from polluting the public release release repo while enabling 1-command WSL bundle shipping and automated CI-gated merges.

## ADR-002: Zero Custom Anchor Program for Mainnet Execution
- **Date:** 2026-12-08
- **Status:** Accepted
- **Decision:** Execute mainnet trades using `@solana/wallet-adapter`, a dedicated policy-bounded autonomous execution wallet, Jupiter Swap & Quote API, Solana Actions/Blinks, and the Solana Memo Program — with no custom Anchor smart contract.
- **Rationale:** Delivers 100% mainnet-ready execution and immutable Solscan receipts within a v1 sprint without smart-contract audit overhead.

## ADR-003: Unified OpenPineScript Runtime (Browser Web Worker + Node Worker)
- **Date:** 2026-12-08
- **Status:** Accepted
- **Decision:** Use OpenPineScript to execute identical transpiled JS in both the browser Web Worker (for instant Dev/Holdout replay) and the persistent Node.js execution worker (for 24/7 live bar evaluation).
- **Rationale:** Eliminates strategy-parity drift between backtesting and live execution and avoids requiring traders or auditors to rewrite Pine Script or pay for TradingView.

## ADR-004: Real CLMM Depth via Jupiter Quote Ladder + Market Data Regime Data
- **Date:** 2026-12-08
- **Status:** Accepted
- **Decision:** Construct live slippage curves from parallel Jupiter quotes (`$100` → `$50K`) and model historical weekend/after-hours slippage from Market Data Solana OHLCV volume ratios and cross-venue basis spread (`basis_bps`), excluding Ondo `*on` tokens and never calling `/liquidity_events`.
- **Rationale:** Directly answers the Trading track's core evaluation question (*"Are the numbers right, and is the risk handled?"*) while respecting live-verified Market Data API constraints.
