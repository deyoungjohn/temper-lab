---
name: temper-design-system
palette:
  light:
    bg: "#ffffff"
    surface: "#ffffff"
    surface_2: "#f5f5f5"
    text: "#0a0a0a"
    muted: "#6b6b6b"
    border: "#e5e5e5"
    accent: "#0a0a0a"
    accent_hover: "#262626"
    accent_ink: "#ffffff"
  dark:
    bg: "#0a0a0a"
    surface: "#121212"
    surface_2: "#1c1c1c"
    text: "#fafafa"
    muted: "#a1a1a1"
    border: "#262626"
    accent: "#fafafa"
    accent_hover: "#e5e5e5"
    accent_ink: "#0a0a0a"
  semantic:
    success_light: "#166534"
    success_dark: "#86efac"
    warn_light: "#854d0e"
    warn_dark: "#fde047"
    danger_light: "#991b1b"
    danger_dark: "#fca5a5"
    info_light: "#1e3a8a"
    info_dark: "#93c5fd"
typography:
  sans: "Inter (self-hosted via @fontsource/inter — zero Google Fonts)"
  mono: "ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace"
---

# DESIGN.md — Temper Visual & Interaction Design System

## 1. Visual Theme & Atmosphere
Temper is a high-precision, neutral **monochrome black-and-white** financial risk terminal and public product suite built for Solana xStocks traders. Every surface, card, control, and typography level relies on crisp luminance contrast (`#ffffff` / `#f5f5f5` / `#0a0a0a` in Light Mode; `#0a0a0a` / `#121212` / `#1c1c1c` / `#fafafa` in Dark Mode) with zero decorative neon gradients or purple/blue SaaS chrome.

Color is reserved strictly for **earned semantic signal**:
- **Pass / Unlocked (`GATE_PASS` / `ALLOWED`):** Muted emerald tint (`--success` / `--success-bg`).
- **Warning / Auto-TWAP (`WARN`):** Muted amber tint (`--warn` / `--warn-bg`).
- **Fail / Blocked (`ERROR` / `LOOKAHEAD_BIAS` / `BLOCKED`):** Muted crimson tint (`--danger` / `--danger-bg`).

## 2. Color Palette & Dual-Mode Tokens
Theme state is controlled via `next-themes` (`attribute="data-theme"`, `defaultTheme="dark"`, `enableSystem={true}`) paired with CSS custom properties in `apps/web/src/app/globals.css`:

| Token | Light Mode | Dark Mode | Role |
| :--- | :--- | :--- | :--- |
| `--bg` | `#ffffff` | `#0a0a0a` | Canvas / viewport background |
| `--surface` | `#ffffff` | `#121212` | Floating cards (`rounded-card` = `22px`), sidebar, modals |
| `--surface-2` | `#f5f5f5` | `#1c1c1c` | Secondary pills, search inputs, subtle hover wells |
| `--text` | `#0a0a0a` | `#fafafa` | Primary headings, body copy, high-contrast figures |
| `--muted` | `#6b6b6b` | `#a1a1a1` | Metadata, axis labels, secondary descriptions |
| `--border` | `#e5e5e5` | `#262626` | Hairline 1px borders (`border-line`) |
| `--accent` | `#0a0a0a` | `#fafafa` | Active nav pills, primary CTAs, sliding tab pill |
| `--accent-ink` | `#ffffff` | `#0a0a0a` | High-contrast label inside `--accent` surfaces |

## 3. Typography (Self-Hosted Inter — Zero Google Fonts)
- **Primary Font:** `Inter` (`400`, `500`, `600`, `700`) imported locally from `@fontsource/inter` in `apps/web/src/app/globals.css`. No external requests to `fonts.googleapis.com` or `fonts.gstatic.com`.
- **Tabular Numerics:** All prices, basis spreads (`bps`), slippage curves, PnL, drawdown percentages, and SHA-256 fingerprints use `tabular-nums` (and `font-mono` for code/hashes).
- **Scale:**
  - Hero Display: `44px–64px`, `font-semibold`, `tracking-[-0.035em]`, `leading-[1.06]`
  - Page Header (`h1`): `26px–28px`, `font-semibold`, `tracking-[-0.02em]`
  - Section Heading: `16px–18px`, `font-semibold`, `tracking-[-0.015em]`
  - Body: `15px` (`0.9375rem`), `leading-relaxed`
  - Micro / Meta / Badges: `12px` (`0.75rem`), `font-medium`

## 4. Motion Primitives & BeUI Interaction System
All interactive motion respects `prefers-reduced-motion: reduce` via `<MotionConfig reducedMotion="user">` and `useReducedMotion()`.

1. **Theme Toggle (`components/motion/theme-toggle.tsx` — adapted from `beui.dev/components/motion/theme-toggle`):**
   - Uses the browser **View Transitions API** with `variant="rectangle"` (`start="bottom-up"`), animating `clip-path: inset(100% 0 0 0)` → `inset(0 0 0 0)` over `400ms ease-out`.
   - Swaps `Sun` / `Moon` icons with a subtle blur-scale transition (`ActionSwapIcon`).
2. **Morph Select (`components/motion/morph-select.tsx` — adapted from `beui.dev/components/motion/select/morph`):**
   - Used for **all** select controls across external and internal pages (Pool selector, Timeframe selector, Strategy Preset selector, Mode selector).
   - Shared-element spring morph between the compact trigger button and the expanded option list with keyboard navigation (`ArrowUp`/`ArrowDown`/`Enter`/`Escape`) and subtle tick sound.
3. **Motion Tabs with Sound (`components/motion/tabs.tsx` — adapted from `beui.dev/components/motion/tabs`):**
   - Used for the **sticky external navigation bar** and all in-app tab strips.
   - Spring sliding pill indicator (`stiffness: 245, damping: 36, mass: 1.2`) with clipped high-contrast foreground text mask.
   - Plays a soft synthesized **Web Audio API** tactile tick (`lib/sound.ts`) on tab selection (muted automatically if `prefers-reduced-motion` or audio unavailable).

## 5. Layout Architecture

### External Marketing & Docs Suite (Sticky BeUI Tabs Navbar)
Every external route shares a sticky floating monochrome header (`sticky top-0 z-40 backdrop-blur-md`) containing:
- Brand mark (`Temper`) on the left
- Centered **BeUI Motion Tabs** (`sound={true}`) with one tab per external route:
  - `/` — **Home** (Landing page: Hero with subtle monochrome radial atmosphere & 3 live stat cards, Pipeline routing visual, Honesty metrics strip, 2×3 Why Temper bento grid, Verified xStocks ticker strip, FAQ accordion, high-contrast CTA banner, Footer)
  - `/for-traders` — **For Traders** (Why 24/7 Solana AMM liquidity breaks naive Nasdaq scripts, 3-line filter breakdown, Auto-TWAP, Risk Firewall, Memo v2 audit trail)
  - `/docs` — **Docs** (Architecture, 4 Static Linter rules, 7-Criteria Pre-Flight Gate, Risk Firewall policy checks, SPL Memo v2 JSON schema, REST API reference)
  - `/demo` — **Demo** (Self-contained interactive Pine Script playground running live OpenPineScript replay, linting, CLMM depth, Pre-Flight Gate, and Risk Firewall with zero wallet or API key required)
- Right actions: **BeUI Rectangle ThemeToggle** + `Launch App` pill CTA (`/app`)

### Internal App Shell (`/app/*` — Solverr Floating-Card Blueprint)
All internal routes share the floating-card shell (`apps/web/src/app/app/layout.tsx` + `template.tsx`):
- **SSR Cookie Persistence:** Reads `temper_sidebar` cookie server-side so collapsed (`72px`) vs. expanded (`240px`) renders with zero hydration flash.
- **Floating Desktop Sidebar:** `sticky top-0 h-dvh py-3 pl-3 sm:py-4 sm:pl-4`, `rounded-card` (`22px`), `border border-line bg-surface shadow-card`, live command/page search bar, `MAIN_NAV` + `FOOTER_NAV`, BeUI `ThemeToggle`, and bottom-pinned workspace/network switcher.
- **Mobile Bar + Slide-In Drawer (`< 768px`):** Sticky floating top bar opening a `-104%` spring `<Drawer />` with focus trap and auto-close above `md`.
- **Route Transition (`template.tsx`):** `animate-page-in [animation-fill-mode:backwards]` (`260ms`, `translateY(8px)` → `0`) leaving zero lingering `transform` so fixed modals/drawers stay viewport-anchored.
- **3-Layer Page Anatomy:** Floating `<PageHeader />` → `grid auto-rows-fr grid-cols-2 xl:grid-cols-4` `<KpiCard />` grid → `<SectionCard />` blocks.
- **Internal Routes:**
  - `/app` — **Terminal** (Pine Editor, Lightweight Charts + Basis sub-pane, CLMM Depth & Auto-TWAP, Pre-Flight Gate, Risk Firewall)
  - `/app/strategies` — **Strategies** (Preset & custom Pine scripts, SHA-256 fingerprints, lint status, 1-click load in Terminal)
  - `/app/markets` — **Markets** (All 10 verified Raydium CLMM xStocks pools, live liquidity, 24h volume, basis spread, interactive CLMM depth sizer)
  - `/app/firewall` — **Risk Firewall** (Live policy thresholds, interactive signal & `+140 bps` spike tester, blocked-trade audit log, SPL Memo v2 byte inspector)
  - `/app/passports` — **Passports** (Cryptographic `GATE_PASS` & Strategy Passport ledger, Enforced-by-Code vs. Measured Honesty Table)
  - `/app/settings` — **Settings** (Execution mode `Ask` vs `Auto`, scoped policy limits, RPC & telemetry health, theme preference)
