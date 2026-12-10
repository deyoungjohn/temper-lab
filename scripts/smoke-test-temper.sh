#!/usr/bin/env bash
set -euo pipefail

# smoke-test-temper.sh — End-to-end smoke test for all Temper UI pages and API endpoints
# Usage: bash smoke-test-temper.sh [https://temper.incepture.dev]

BASE_URL="${1:-https://temper.incepture.dev}"

python3 - "$BASE_URL" <<'PY'
import json
import sys
import urllib.error
import urllib.request

BASE = sys.argv[1].rstrip("/")
FAILS = 0

def req(path, method="GET", body=None):
    data = json.dumps(body).encode("utf-8") if body is not None else None
    headers = {"Content-Type": "application/json"} if data is not None else {}
    r = urllib.request.Request(f"{BASE}{path}", data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(r, timeout=15) as resp:
            return resp.status, dict(resp.headers), resp.read().decode("utf-8", "replace")
    except urllib.error.HTTPError as e:
        return e.code, dict(e.headers), e.read().decode("utf-8", "replace")
    except Exception as e:
        return 0, {}, str(e)

def check(ok, label, detail=""):
    global FAILS
    tag = "PASS" if ok else "FAIL"
    if not ok:
        FAILS += 1
    suffix = f" -> {detail}" if detail else ""
    print(f"  [{tag}] {label}{suffix}")

print(f"Smoke-testing Temper at {BASE}\n")
print("=== 1. UI PAGES (11 routes) ===")
pages = [
    "/",
    "/for-traders",
    "/docs",
    "/demo",
    "/app",
    "/app/strategies",
    "/app/markets",
    "/app/firewall",
    "/app/passports",
    "/app/settings",
    "/passport/nvda-us-session-v1",
]
for p in pages:
    c, _, _ = req(p)
    check(c == 200, f"GET {p}", f"HTTP {c}")

print("\n=== 2. HEALTH & TELEMETRY ===")
c, _, b = req("/api/health")
check(c == 200, "GET /api/health", f"HTTP {c} | {b[:180]}")

c, _, b = req("/api/health/market-data")
check(c == 200, "GET /api/health/market-data", f"HTTP {c} | {b[:200]}")

print("\n=== 3. POOLS, OHLCV, BASIS & CLMM DEPTH ===")
c, _, b = req("/api/pools")
pools = json.loads(b).get("pools", []) if c == 200 else []
nvdax = next((x["poolAddress"] for x in pools if x.get("ticker") == "NVDAx"), None)
check(c == 200 and len(pools) >= 8 and bool(nvdax), "GET /api/pools", f"HTTP {c} | {len(pools)} pools | NVDAx={nvdax}")

if nvdax:
    c, _, b = req(f"/api/pools/{nvdax}/ohlcv?timeframe=15m")
    d = json.loads(b) if c == 200 else {}
    bars = d.get("bars", [])
    check(c == 200 and len(bars) > 0, "GET /api/pools/NVDAx/ohlcv?15m", f"HTTP {c} | bars={len(bars)} | source={d.get('source')}")

    c, _, b = req(f"/api/pools/{nvdax}/basis")
    raw = json.loads(b) if c == 200 else {}
    d = raw.get("basis", raw) if isinstance(raw, dict) else {}
    check(c == 200 and "basisBps" in d, "GET /api/pools/NVDAx/basis", f"HTTP {c} | basisBps={d.get('basisBps')} | poolPx={d.get('solanaPoolPriceUsd')} | refPx={d.get('globalRefPriceUsd')}")

    c, _, b = req(f"/api/pools/{nvdax}/depth")
    d = json.loads(b).get("ladder", {}) if c == 200 else {}
    pts = d.get("points", [])
    check(c == 200 and len(pts) == 5, "GET /api/pools/NVDAx/depth", f"HTTP {c} | tiers={len(pts)} | source={d.get('source')}")

print("\n=== 4. PASSPORTS, SOLANA BLINKS & TRADINGVIEW WEBHOOKS ===")
c, _, b = req("/api/passports")
passports = json.loads(b).get("passports", []) if c == 200 else []
check(c == 200 and len(passports) >= 1, "GET /api/passports", f"HTTP {c} | count={len(passports)}")

c, h, _ = req("/api/actions/mirror/nvda-us-session-v1")
hl = {k.lower(): v for k, v in h.items()}
check(
    c == 200 and hl.get("x-action-version") == "2.1.3" and hl.get("access-control-allow-origin") == "*",
    "GET /api/actions/mirror/nvda-us-session-v1",
    f"HTTP {c} | X-Action-Version={hl.get('x-action-version')} | ACAO={hl.get('access-control-allow-origin')}",
)

c, _, b = req(
    "/api/actions/mirror/nvda-us-session-v1?amountUsd=25",
    "POST",
    {"account": "11111111111111111111111111111111"},
)
d = json.loads(b) if c == 200 else {}
check(
    c == 200 and d.get("type") == "transaction" and len(d.get("transaction", "")) > 0,
    "POST /api/actions/mirror/nvda-us-session-v1",
    f"HTTP {c} | type={d.get('type')} | txLen={len(d.get('transaction', ''))}",
)

c, _, b = req("/api/webhook/tv")
d = json.loads(b) if c == 200 else {}
check(
    c == 200 and "mode" in d,
    "GET /api/webhook/tv",
    f"HTTP {c} | mode={d.get('mode')} | live={d.get('liveEventCount')} | total={d.get('totalEventCount')}",
)

c, _, b = req(
    "/api/webhook/tv",
    "POST",
    {
        "ticker": "NVDAx",
        "action": "buy",
        "price": 133.50,
        "notionalUsd": 250,
        "passportId": "nvda-us-session-v1",
        "simulated": True,
    },
)
d = json.loads(b) if c == 200 else {}
check(
    c == 200 and d.get("accepted") is True and (d.get("memoBytes") or 0) > 0,
    "POST /api/webhook/tv (clean sim)",
    f"HTTP {c} | accepted={d.get('accepted')} | reason={d.get('reason')} | memoBytes={d.get('memoBytes')}",
)

c, _, b = req(
    "/api/webhook/tv",
    "POST",
    {
        "ticker": "NVDAx",
        "action": "buy",
        "price": 133.50,
        "notionalUsd": 250,
        "passportId": "nvda-us-session-v1",
        "simulated": True,
        "basisBpsOverride": 140,
    },
)
d = json.loads(b) if c == 200 else {}
check(
    c == 200 and d.get("accepted") is False and d.get("reason") == "BASIS_SPREAD_BREACH",
    "POST /api/webhook/tv (+140bps breach)",
    f"HTTP {c} | accepted={d.get('accepted')} | reason={d.get('reason')}",
)

print("\n" + ("ALL CHECKS PASSED!" if FAILS == 0 else f"FAILED: {FAILS} check(s)"))
sys.exit(0 if FAILS == 0 else 1)
PY
