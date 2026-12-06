# Master UI & Frontend Design Prompt Reference

> **Purpose:** Reusable master prompt & design-system specification capturing the exact aesthetic built for `CattleWeight` — blending **Google Antigravity**, **Samsung**, and **OPPO** hardware-flagship restraint with subtle smoked glassmorphism, `Inter` typography, and interactive physics. Copy or adapt this prompt in any future web or Flutter project!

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
   - Tight negative letter-spacing on headings (`-0.75px` to `-0.9px`) and hero metrics (`-1.5px` to `-2.0px`).
   - Enable `tabular-nums` (`FontFeature.tabularFigures()`) on all live counters, measurements, and latency numbers so digits never jitter during animations.

3. **Interactive Physics Background (Mouse-Repulsion Particle Field, No Cursor Circle):**
   - Render ~110 crisp micro-particles drifting gently around home anchors on the canvas.
   - Apply spring-damper cursor repulsion (`radius ≈ 175px`) so particles noticeably push away and connect subtle thin filaments near pointer movement, returning smoothly to equilibrium.
   - **Never** draw an intrusive glowing halo circle stuck to the mouse cursor itself.

4. **Navigation & De-Congested Page Architecture:**
   - **Adaptive & Collapsible Navigation:**
     - Desktop (`≥ 860px`): Translucent smoked-glass left sidebar with a smooth collapse toggle (`256px` full rail ↔ `76px` icon-only rail with hover tooltips).
     - Mobile (`< 860px`): Translucent frosted bottom navigation bar.
   - **Summary Cards + Modal Configuration Pattern (Anti-Clutter Rule):**
     - Include a clean row of 3–4 summary metric cards at the top of every major page for instant overview.
     - Do **not** stack bulky inline parameter/settings forms between summary cards and the primary workspace (e.g., upload/canvas area). Instead, make summary cards clickable and provide a clean `"Configure"` header button that opens a focused modal dialog.

5. **Authentication UX Standards:**
   - Keep the Sign-In / Create Account screen uncluttered: a single centered smoked-glass card (`max-width: 420px`) floating over the interactive particle canvas.
   - Always include a **Show / Hide Password eye toggle** on password and confirm-password inputs.
   - On account creation, render a clean, minimal **4-segment live Password Strength bar** (`Weak` → `Fair` → `Good` → `Strong`) with live requirement indicators (`8+ chars`, `Uppercase`, `Number`, `Symbol`).

6. **Charts, Micro-Animations & Brand Assets:**
   - Animate data visualizations (smooth cubic Bezier spline curves with subtle gradient area fill, animated stage progress bars, and count-up hero numbers) using `easeOutCubic` curves (`250ms–800ms`).
   - Ensure all logos use `contain` scaling with generous padding so artwork is **never** cropped at any viewport or collapsed-sidebar width.
   - On Web, use semantic HTML landmarks (`<main>`, `aria-label`) and include complete SEO, Open Graph (`og:*`), and Twitter Card (`twitter:*`) metadata.
```
