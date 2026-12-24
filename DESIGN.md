# KiloMoo Design System (`DESIGN.md`)

**World:** **Field Ledger & Optical Cobalt** — inspired by modern daylight-first livestock platforms (AgriWebb, Herdwatch, CattleMax) anchored directly to the exact brand pigments of the KiloMoo logo.

## 1. Color Palette (Logo-Anchored & Daylight-Legible)

| Token | Light Mode (Default — Limestone Field) | Dark Mode (Night Barn) | Source / Purpose |
| --- | --- | --- | --- |
| `canvas` | `#F6F5F1` | `#0B1220` | Glare-free warm limestone paper / deep logo midnight |
| `surfaceWell` | `#ECEAE3` | `#111A2C` | Recessed strips, inputs, table headers |
| `card` / `cardSolid` | `#FFFFFF` | `#152036` | Flat ledger surfaces (1px rule, zero shadow soup) |
| `cardElevated` | `#FAF9F6` | `#1B2945` | Subtle hover / active surface |
| `separator` | `#DDDAD0` | `#24324D` | Crisp architectural hairlines & row dividers |
| `borderHover` | `#BCB7AA` | `#3B4F75` | Interactive hover border |
| `accent` (Logo Cobalt) | `#2B56C6` | `#5B96F7` | Primary CTAs, active selections, focus rings (sampled from logo `#3058C8`) |
| `brandInk` (Logo Midnight) | `#0A1633` | `#080E1A` | Desktop sidebar, brand bands, footer, primary ink (`#081838` in logo) |
| `emerald` (Logo Crosshair) | `#1E8E4E` | `#38C870` | Verified sticker, target met, positive daily gain (`#38C870` in logo) |
| `amber` (Sticker / Alert) | `#B45309` | `#F59E0B` | Reference sticker accent & weigh-in reminders |
| `red` | `#C53030` | `#EF4444` | Destructive actions & errors |
| `label` | `#0A1633` | `#F4F6FA` | Primary text (>15:1 contrast) |
| `secondaryLabel` | `#445066` | `#B4C0D4` | Secondary body & metadata (>7:1 contrast) |
| `tertiaryLabel` | `#5C677A` | `#8896AE` | Muted hints & captions (>5:1 contrast) |

## 2. Typography

- **Display / Headings:** `Archivo` (sturdy geometric grotesk, `w700`/`w800`, tracking `-0.02em` to `-0.03em`).
- **Body / UI:** `Public Sans` (distinct digit & ear-tag legibility: `1`, `I`, `l` never collide outdoors).
- **Data / Equations / Tag IDs:** `JetBrains Mono` strictly for formulas, tabular weights, and ear-tag identifiers (`tabular-nums` on every figure).

## 3. Shape, Elevation & Motion

- **Radius:** `10px` cards/panels, `8px` buttons/inputs, `999px` small status chips/tags only.
- **Elevation:** **Border OR shadow, never both.** Default panels use flat `1px` `separator` hairlines on the limestone canvas with zero ambient drop shadows.
- **Motion:** `HigMotion.easeOut` (`Cubic(0.23, 1, 0.32, 1)`), press scale `0.97` (`100ms`), tab switches `150ms`, panel reveals `200ms`. Zero `ease-in` curves on UI controls. Zero decorative floating particles anywhere.
- **Touch Targets:** Minimum `44–50dp` height on primary field actions for outdoor one-handed use.
