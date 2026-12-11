---
name: Temper (TradingView-Upgraded)
colors:
  surface: '#131722'
  surface-elevated: '#1E222D'
  surface-light: '#FFFFFF'
  surface-light-soft: '#F0F3FA'
  on-surface: '#D1D4DC'
  on-surface-light: '#131722'
  primary: '#2962FF'
  primary-hover: '#1E53E5'
  primary-container: '#E3F2FD'
  secondary: '#787B86'
  accent-bull: '#089981'
  accent-bear: '#F23645'
  accent-warn: '#FB8C00'
  accent-passport: '#7B61FF'
  outline: '#2A2E39'
  outline-light: '#E0E3EB'
---

# Design System: Temper (TradingView-Upgraded)

> Structured using `extract-design-md` (adapted from `google-labs-code/stitch-skills`, Apache-2.0 license). TradingView chart and semantic color tokens (`#2962FF`, `#131722`, `#1E222D`, `#089981`, `#F23645`, `#FB8C00`, `#D1D4DC`, `#787B86`) were verified against TradingView's official Charting Library documentation.

## 1. Visual Theme & Atmosphere

Temper pairs TradingView's high-contrast, precision financial-terminal aesthetic with crisp editorial clarity across both dark and light modes. Rather than flat monochrome black-and-white, the interface anchors on a cool Midnight Slate canvas (`#131722`) and elevated Charcoal Panels (`#1E222D`) in dark mode—or crisp Porcelain White (`#FFFFFF`) and Cool Mist (`#F0F3FA`) in light mode—energized by TradingView Electric Blue (`#2962FF`) for primary actions and active navigation, Bullish Emerald Teal (`#089981`) for passing gates and upward candles, Bearish Coral Red (`#F23645`) for risk blocks and drawdowns, and Pre-Market Amber (`#FB8C00`) for weekend drag and session warnings.

Density is calibrated for rapid quantitative scanning: tight tabular numbers, 1px hairline borders, unified horizontal tab docks to eliminate scattered cards, and a hard global ceiling of 10 rows per table backed by spring-animated pagination.

## 2. Color Palette & Roles

### Primary Foundation
- **Midnight Chart Canvas** (`#131722`): Primary dark-mode root canvas and chart backdrop.
- **Elevated Terminal Slate** (`#1E222D`): Dark-mode floating sidebar, KPI cards, and analysis panels.
- **Graphite Hairline** (`#2A2E39`): Crisp 1px borders and secondary hover fills in dark mode.
- **Porcelain Canvas** (`#FFFFFF`): Primary light-mode page floor and card surface.
- **Cool Mist Surface** (`#F0F3FA`): Light-mode secondary fills, alternating bands, and hover plates.
- **Silver Hairline** (`#E0E3EB`): Light-mode 1px structural borders.

### Accent & Interactive
- **TradingView Electric Blue** (`#2962FF`): Primary CTAs, active sidebar indicator, active page pill, Fast EMA overlay, and focus rings.
- **Deep Cobalt Hover** (`#1E53E5`): Hover and active press state for Electric Blue actions.
- **Ice Blue Container** (`#E3F2FD` light / `rgba(41, 98, 255, 0.16)` dark): Soft badge and callout tint for info and interactive highlights.
- **Passport Violet** (`#7B61FF`): Cryptographic Strategy Passport and SPL Memo v2 identifiers.

### Typography & Text Hierarchy
- **Crisp Terminal Silver** (`#D1D4DC`): Primary dark-mode headings, active labels, and chart text.
- **Midnight Ink** (`#131722`): Primary light-mode headings and emphasized values.
- **Slate Muted** (`#787B86`): Secondary descriptions, axis ticks, and table headers across both themes.

### Functional States
- **Bullish Emerald Teal** (`#089981`): Upward candlesticks, `GATE_PASS`, positive PnL, and live Solana telemetry dots.
- **Bearish Coral Red** (`#F23645`): Downward candlesticks, `FIREWALL_BLOCK`, negative PnL, and static linter errors.
- **Pre-Market Amber** (`#FB8C00`): Slow EMA overlay, weekend/extended-hours regime shading, and non-blocking warnings.

## 3. Typography Rules

- **Primary Sans Family:** Hardcoded self-hosted **Inter** (`@fontsource/inter` weights `400`, `500`, `600`, `700`; zero external Google Fonts requests) for clean editorial neutrality and legible small UI labels.
- **Code & Financial Telemetry:** Monospace with `tabular-nums` for Pine Script source, SHA-256 digests, basis spreads, and price ladders.

| Role | Size | Weight | Tracking | Usage |
| :--- | :--- | :--- | :--- | :--- |
| Display Hero | 48–60px | 600 (SemiBold) | `-0.03em` | Marketing landing headline |
| Page Title | 24–28px | 600 (SemiBold) | `-0.025em` | App Shell `PageHeader` |
| Section Heading | 16–18px | 600 (SemiBold) | `-0.015em` | `SectionCard` and dock headers |
| Body / Table Cell | 13–14px | 400 (Regular) | `0` | Descriptions, docs, table cells |
| Micro Label / Badge | 11px | 600 (SemiBold) | `+0.06em` | Uppercase table headers, status pills |

## 4. Component Stylings

- **Buttons:** Compact `8px` (`rounded-control`) developer-ergonomic corners. Primary actions fill with TradingView Electric Blue (`#2962FF`) and crisp white text; secondary actions use surface fill with 1px hairline borders.
- **Cards & Containers:** Soft `12px` (`rounded-card`) panels with 1px structural hairlines (`#2A2E39` dark / `#E0E3EB` light) and restrained drop shadows (`0 4px 12px rgba(0,0,0,0.06)`).
- **Navigation & App Shell:** Floating collapsible sidebar (`240px` ↔ `72px`) with SSR cookie persistence and a spring-animated Electric Blue active pill (`layoutId`). Global `scrollbar-gutter: stable` eliminates horizontal layout shake when switching between short and tall views.
- **Motion Primitives (BeUI):**
  - `ThemeToggle`: View Transitions API rectangle wipe between dark (`#131722`) and light (`#FFFFFF`).
  - `MorphSelect`: Spring popover selector for pools, strategy presets, and execution settings.
  - `Tabs` (with sound): Sliding spring pill with Web Audio tick for sticky marketing nav, docs, timeframe switcher, and the unified Terminal analysis dock.
  - `Pagination`: Spring-animated page pill enforcing a strict **≤ 10 rows per page** rule on every table across the site.
- **Signature Chart Component (`TemperChart`):** Clean Lightweight Charts candlestick canvas (`#089981` / `#F23645`) with Fast EMA (`#2962FF`) and Slow EMA (`#FB8C00`), live theme sync, and a toggleable Trade Markers control (off by default to keep candlesticks 100% unobstructed).

## 5. Layout Principles

- **Max Content Width:** `1280px` inside the App Shell; `1152px` (`max-w-6xl`) on marketing pages.
- **Terminal Architecture:** Three disciplined zones—(1) compact top control strip, (2) 5/7 split Pine Editor + clean TradingView Chart & 4-KPI strip, and (3) unified horizontal BeUI Tabs dock (Simulated Fills, 7-Point Gate, CLMM Depth, Risk Firewall) replacing scattered vertical cards.
- **Row Cap:** Zero tables or logs anywhere in the app may render more than 10 rows simultaneously; overflow paginates via BeUI Motion Pagination.

## 6. Design System Notes for Stitch Generation

Use these descriptors when generating or iterating screens: *"TradingView-inspired precision financial terminal on a deep Midnight Slate canvas (`#131722`) with Elevated Terminal Slate cards (`#1E222D`), crisp Graphite Hairlines (`#2A2E39`), Electric Blue (`#2962FF`) primary actions and active navigation pills, Bullish Emerald Teal (`#089981`) and Bearish Coral Red (`#F23645`) status indicators, self-hosted Inter typography, and tabular monospace metrics."*

- **Prompt Ingredient — Terminal Dock:** *"Build a 12-column Pine Script trading terminal on `#131722` with a 5-column dark code editor on the left, a 7-column unobstructed `#089981`/`#F23645` candlestick chart on the right, and a full-width horizontal segmented tab bar below switching between Paginated Fills (max 10 rows), 7-Point Pre-Flight Gate, CLMM Depth Ladder, and Risk Firewall."*
- **Prompt Ingredient — Floating App Shell:** *"Design a collapsible left floating sidebar card on `#1E222D` with a spring-sliding `#2962FF` active pill, stable scrollbar gutter, and 3-layer main canvas (`PageHeader`, 4-column `KpiCard` strip, and `SectionCard` with spring pagination)."*

*To sync with Google Stitch locally, copy this file to `.stitch/DESIGN.md`.*

## Site-Wide UI Invariants
- **Table Pagination (`<= 10` rows/page):** Every data table uses `MotionPagination` (`apps/web/src/components/motion/pagination.tsx`) capped at `<= 10` rows per page.
- **Stepped Range Sliders:** Every range slider across the site uses `SteppedRangeSlider` (`apps/web/src/components/motion/stepped-range-slider.tsx`, inspired by `beui.dev/components/motion/range-slider/stepped`); raw `<input type="range">` is prohibited.
- **Zero Button Arrows:** Never render directional arrow icons (`ArrowRight`, `ArrowLeft`, `ArrowUpRight`, `→`, `↗`) inside buttons or CTA links.
