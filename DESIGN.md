# Temper — Design System (`DESIGN.md`)

Temper adopts an Expo-inspired quietly-confident developer-platform aesthetic: pure white canvas (`#ffffff`) with a soft sky-blue atmospheric gradient wash behind the hero (`#cfe7ff` → `#a8c8e8`), near-black editorial ink (`#171717`), pure black (`#000000`) primary CTAs at `8px` developer radius, `#0d74ce` reserved strictly for inline body links, and dark `#171717` inverted IDE/code surfaces for crisp visual rhythm—paired with full dark-mode support (`#0a0a0c` canvas, `#141417` cards, `#ffffff` primary CTA, `#47c2ff` inline links).

## 1. Color Tokens

| Role | Light (`:root`) | Dark (`[data-theme="dark"]`) | Usage |
| :--- | :--- | :--- | :--- |
| `bg` | `#ffffff` | `#0a0a0c` | Page floor |
| `bg-soft` | `#fafafa` | `#111114` | Subtle alternating section band |
| `surface` | `#ffffff` | `#141417` | Cards, floating sidebar, panels |
| `surface-2` | `#f0f0f3` | `#1c1c21` | Badges, icon plates, secondary fills |
| `surface-dark` | `#171717` | `#171717` | Dark IDE mockup, code blocks, inverted cards |
| `fg` (`--text`) | `#171717` | `#f5f5f7` | Display headings and primary text |
| `muted` | `#60646c` | `#b0b4ba` | Running body copy and secondary labels |
| `line` (`--border`) | `#dcdee0` | `#26262c` | Crisp 1px panel outlines |
| `accent` | `#000000` | `#ffffff` | Primary CTA fill (`8px` radius; never blue) |
| `accent-ink` | `#ffffff` | `#000000` | Text on primary CTA |
| `link` | `#0d74ce` | `#47c2ff` | Inline text links only (never on CTAs) |
| `sky-light / mid` | `#cfe7ff / #a8c8e8` | `#132c47 / #0c1b2e` | Hero-only atmospheric radial wash |
| `success` | `#16a34a` | `#22c55e` | `GATE_PASS`, live telemetry indicators |
| `warn` | `#ab6400` | `#f59e0b` | Weekend drag / linter warnings |
| `preview` | `#8145b5` | `#a855f7` | Strategy Passport / Memo v2 accent |
| `danger` | `#dc2626` | `#eb8e90` | `FIREWALL_BLOCK` / lint errors |

## 2. Typography
- **Hardcoded Self-Hosted `Inter` Everywhere:** Bundled via `@fontsource/inter` (`400`, `500`, `600`, `700`) in `globals.css`. Zero external Google Fonts requests.
- **Display Weight:** `600` (`font-semibold`) with tight negative tracking (`-0.025em` to `-0.03em`).
- **Code & Financial Telemetry:** Monospace with `tabular-nums` for prices, basis bps, SHA-256 digests, and Pine Script blocks.

## 3. Motion & BeUI Primitives
- **Theme Toggle:** BeUI `ThemeToggle` using the View Transitions API **rectangle** clip-path reveal (`inset(100% 0 0 0)` → `inset(0 0 0 0)`).
- **Selects:** BeUI `MorphSelect` spring popover for all select controls (pool selector, preset selector, execution mode, slippage cap).
- **Tabs & Sticky Navbar:** BeUI `Tabs` with sliding spring pill and Web Audio tactile tick sound (`sound` prop) for all tab bars and the sticky external navbar.

## 4. Route Architecture
- **External Marketing Suite (Sticky BeUI Tabs Nav):** `/`, `/for-traders`, `/docs`, `/demo`.
- **Internal Floating-Card App Shell (`/app/*`):** `240px` ↔ `72px` collapsible floating sidebar with `temper_sidebar` SSR cookie persistence, mobile sticky bar + `-104%` spring `Drawer`, `template.tsx` `animate-page-in`, and 3-layer `PageHeader` → `KpiCard` → `SectionCard` anatomy across `/app`, `/app/strategies`, `/app/markets`, `/app/firewall`, `/app/passports`, `/app/settings`.
