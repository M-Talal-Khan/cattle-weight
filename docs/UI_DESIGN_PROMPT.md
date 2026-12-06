# Master UI & Frontend Design Prompt Reference

> **Purpose:** Reusable master prompt & design-system specification capturing the exact aesthetic built for `CattleWeight` — blending **Google Antigravity**, **Samsung**, and **OPPO** hardware-flagship restraint with **Asymmetric Bento Grids**, subtle smoked glassmorphism, `Inter` typography, interactive spiderweb particle physics, and non-blocking async queue UX. Copy or adapt this prompt in any future web or Flutter project!

---

## Copy-Pasteable Master Frontend Prompt

```markdown
### Master UI & Frontend Engineering Guidelines

1. **Aesthetic Direction (Hardware-Flagship Restraint — Antigravity / Samsung / OPPO):**
   - Prioritize architectural whitespace, calm visual hierarchy, and monochrome smoked glass over flashy gradients.
   - **Avoid "AI-generated" visual clichés:** NO rainbow purple-pink-cyan text gradients, NO sparkle emojis/badges, NO cartoon colored icon boxes, and NO green accents.
   - **Color System:**
     - **Dark Mode (Default — Matte Obsidian):** Canvas `#090A0F`, Smoked Glass Cards `rgba(255, 255, 255, 0.06)` with `BackdropFilter` (`blur: 18px–24px`), Elevated Dialogs `#12141C`, Hairline Borders `1px solid rgba(255, 255, 255, 0.12)`, Primary Text `#F8FAFC`, Secondary `#94A3B8`, Muted `#64748B`, Precision Accent `#3B82F6` (Cobalt) and `#F59E0B` (Amber for warnings/markers only).
     - **Light Mode (Architectural Pearl):** Canvas `#F7F8FA`, Frosted White Cards `rgba(255, 255, 255, 0.85)`, Borders `#E2E6EE`, Primary Text `#0B0F19`, Secondary `#525E71`.
   - **Primary CTA Buttons:** High-contrast solid monochrome (`#F1F5F9` white button with `#090A0F` dark text in Dark Mode; `#0B0F19` deep ink button with white text in Light Mode), `11px` radius, subtle hover brightness + `1.01x` scale, `0.98x` press spring.

2. **Typography (`Inter`):**
   - Use **Inter** across the entire application (`400`, `500`, `600`, `700`).
   - Tight negative letter-spacing on display headlines (`-1.5px` to `-1.8px`), section titles (`-0.4px` to `-0.8px`), and hero metrics (`-2.0px`).
   - Enable `tabular-nums` (`FontFeature.tabularFigures()`) on all live counters, measurements, and latency numbers so digits never jitter during animations.

3. **Interactive Spiderweb / Plexus Particle Background (No Cursor Blob Halo):**
   - Render ~98 crisp micro-particles drifting gently around home anchors on the canvas.
   - Connect nearby particle pairs (`distance < 152px`) with a visible geometric constellation / spiderweb mesh (`opacity ~ 0.16–0.22` at rest, brightening up to `0.60` with cobalt energy near cursor movement, plus crisp tethers within `150px` of the pointer).
   - Apply spring-damper cursor repulsion (`radius ≈ 175px`) so nodes noticeably push away and stretch the web dynamically, returning smoothly to equilibrium.
   - **Never** draw an opaque/glowing circular blob halo stuck to the mouse cursor itself.

4. **Asymmetric Bento Grid Architecture & Public Entry Flow:**
   - **Public Entry Flow:** Start unauthenticated visitors on a sleek **Public Landing Page** (sticky glass top navbar with Brand Logo, `Overview`, `About`, `Sign In`, and solid `Get Started` CTA) featuring a minimalist hero + **Asymmetric Multi-Span Bento Grid** (`7+5` col row over `4+4+4` col row), plus a dedicated **Bento About Page** accessible both pre-login and inside the authenticated app.
   - **Asymmetric Bento Dashboards:** Structure interior pages using `12-column` Bento proportions (`7+5` or `8+4` desktop splits with `16px` gutters and `20px` uniform tile radii; clean single-column stack on mobile).
   - **Adaptive & Collapsible Navigation:**
     - Desktop (`≥ 860px`): Translucent smoked-glass left sidebar with a smooth collapse toggle (`256px` full rail ↔ `76px` icon-only rail with hover tooltips) and a live numeric badge on active queue routes.
     - Mobile (`< 860px`): Translucent frosted bottom navigation bar.
   - **Summary Cards + Modal Configuration Pattern (Anti-Clutter Rule):**
     - Include a row of 4 summary metric tiles at the top of every major workspace.
     - Never stack bulky inline parameter forms between summary cards and the main workspace; make summary tiles clickable and provide a `"Configure"` header button that opens a focused modal dialog.

5. **Non-Blocking Multi-Item Queue UX (For Heavy AI / Media Tasks):**
   - **Never trap users behind a full-screen blocking spinner** during multi-second AI inference!
   - Pair an `8-col` **Active Stage Bento Tile** on the left with a `4-col` **Live Queue Bento Rail** on the right.
   - Allow multi-file selection and rapid 1-click sample queuing; run fast pre-checks (~0.4s) immediately and auto-advance the Active Stage to the next item awaiting human approval the instant the current item is approved, while heavy inference completes asynchronously in the background queue.

6. **Authentication, Charts & Brand Assets:**
   - Keep Sign-In / Create Account uncluttered: centered `420px` smoked-glass card with `← Back to Overview`, **Show / Hide Password eye toggles**, and a minimal **4-segment live Password Strength bar** (`Weak` → `Fair` → `Good` → `Strong`) + live requirement indicators.
   - Animate charts (cubic Bezier area splines, stage latency bars, and count-up metrics) with `easeOutCubic` curves (`260ms–850ms`).
   - Scale all logos with `contain` + padding so artwork is never cropped, and include semantic HTML (`<main>`, `aria-label`) + Open Graph / Twitter Card metadata on Web.
```
