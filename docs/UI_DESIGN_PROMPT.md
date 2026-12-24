# Master UI & Frontend Design Prompt Reference (KiloMoo Edition)

> **Purpose:** Complete, copy-pasteable master prompt and design-engineering specification capturing every visual, typographic, layout, interaction, and UX decision perfected in **KiloMoo** — ready to reuse as a blueprint in future Web, SaaS, AI, and Flutter applications.

---

## Copy-Pasteable Master Frontend Prompt

```markdown
### Master UI/UX & Product Design Engineering Specification

Approach this interface as a senior product designer and design engineer. Build a calm, spacious, human-friendly commercial software product — NOT a generic AI-generated dark dashboard.

---

#### 1. Copywriting & Information Architecture (Everyday Clarity First)
- **Plain, Human Language on Main Screens:** Use warm, everyday, self-explanatory wording across the Home/Landing page, Dashboard, Studio/Workspace, Guide, and Settings (e.g., *"Three Easy Steps"*, *"Upload Queue"*, *"Needs Check"*, *"Waiting in line"*, *"Processing…"* — adapted naturally to `<PROJECT_DOMAIN>`).
- **Zero Jargon Overload on Entry Pages:** Never dump mathematical equations, neural-network layer names, or internal engineering terms (like *"Asynchronous FIFO Pipeline"* or *"Monocular ViT Back-Projection"*) onto the main landing page or primary user workflow.
- **Research & Technical Depth on Demand (Two-Tier `About` + `/research` Route):** Keep the main in-app **About** page warm, simple, and layman-focused (why the product is needed, everyday benefits, and 3 simple steps), with one **small subtle button** at the bottom (*"Technical & Research Details →"*) opening the full interactive 8-section **Technical Monograph** hosted on its own shareable route (`/research`) so casual users stay comfortable while researchers, GitHub visitors, and Kaggle readers have complete rigor.
- **HCI Input Ergonomics & Zero Silent Failures:** Never use mystery `...` overflow icons for core actions — use explicit text signifiers (`+ Real Weight`, `Edit`). Limit top page headers to the 2 primary actions (**Hick's Law**), show live unit-conversion previews and domain range guardrails directly underneath numeric inputs, and always display inline validation errors rather than failing silently.

---

#### 2. Borderless Tonal Surface System (Eliminate "AI-Generated" Card Outlines)
- **Anti-Cliché Rules:**
  - **NO** boxy `1px` wireframe borders around every card and inner container.
  - **NO** glowing neon top-border accent lines, rainbow purple-pink-cyan text gradients, glowing-dot hero pill badges (`● Heading` inside a pill bubble), or robotic `01 // ALL_CAPS_SLASH` / `[ 01 Heading ]` pill-shaped button headers. Use clean plain-text eyebrows and editorial underline tabs instead.
  - **NO** decorative dead buttons — every interactive element must perform a real action.
- **Define Hierarchy via Tonal Surface Elevation & Soft Natural Shadows:**
  - **Clean Light Mode (Default Theme):**
    - Base Canvas: `#F4F6FA` (soft cool alabaster)
    - Recessed Wells / Inputs: `#EEF2F7` (borderless filled inputs; `1.5px` `#2563EB` focus ring only when focused)
    - Primary Cards: `#FFFFFF` with `20px–22px` radius and dual soft ambient shadow (`0 8px 28px rgba(15, 23, 42, 0.045)`, `0 2px 6px rgba(15, 23, 42, 0.02)`)
    - Hover / Elevated Surface: `#F8FAFC`
    - Subtle List Divider (inside grouped lists only): `#E5E9F2`
    - Typography Ink: Primary `#0F172A`, Secondary `#475569`, Muted `#526074` (WCAG AA+)
    - Secondary Button (Light): `#FFFFFF` fill + `1px` `#E5E9F2` hairline border + subtle shadow (never blends into `#F4F6FA` canvas)
    - Primary Action Accent: `#2563EB` (Royal Blue) · Marker/Attention: `#D97706` (Warm Amber) · Destructive: `#DC2626`
  - **Warm Charcoal Dark Mode (Refined Studio Dark — Never Cold Pitch-Navy):**
    - Base Canvas: `#141518` (warm matte carbon-charcoal)
    - Recessed Wells / Inputs: `#191B1F`
    - Primary Cards: `#1F2228` (solid velvety surface with `0 8px 24px rgba(0, 0, 0, 0.22)` depth shadow — never washed-out translucent wireframe glass)
    - Hover / Active Surface: `#282C34`
    - Subtle List Divider: `#2C3039`
    - Typography Ink: Primary `#F3F4F6`, Secondary `#B3B9C5`, Muted `#949CAD` (WCAG AA+)
    - Primary Action Accent: `#4F8EF7` (Calm Studio Blue — never harsh neon cyan) · Attention: `#F59E0B` · Destructive: `#EF4444`

---

#### 3. Generous Typography & Anti-Congestion Spacing
- **Primary Font (`Inter`):**
  - Hero Headline: `52px–56px` desktop / `40px` mobile, weight `800`, tracking `-1.8px`, line-height `1.08`.
  - Page Titles: `36px`, weight `800`, tracking `-1.1px`, subtitle `16.5px` (`height: 1.56`).
  - Section Headings: `30px–32px`, weight `700–800`.
  - Card Titles: `21px–22px`, weight `700`; Card Body / Subtitles: `15.5px–16.5px` (`height: 1.58–1.62`) — avoid tiny, cramped `11px–12px` body text.
  - KPI Stat Values: `27px–30px`, weight `800` with `tabular-nums` (`FontFeature.tabularFigures()`) so animated counters never jitter.
  - Buttons: `48px–52px` height, `15px` label (`w600`), `13px` border radius, `22px` horizontal padding.
- **Technical Monospace (`JetBrains Mono`):** Reserve strictly for mathematical formulas and benchmark numbers inside the **About** page.
- **Breathing Room & Viewport Utilization:**
  - Use wide responsive containers (`maxWidth: 1320px–1360px`, horizontal padding `clamp(20px, 4.5vw, 56px)`) so large displays don't leave huge empty margins, while keeping text paragraphs constrained to readable `570px–760px` line lengths.
  - Maintain `24px–28px` grid gutters, `30px` card padding, and `80px–92px` vertical spacing between major page sections.

---

#### 4. Subtle Interactive Spiderweb / Particle Network Background
- Render subtle micro-particles (`72` desktop / `28` mobile `< 600px`) drifting gently around normalized home anchors via a `ChangeNotifier` repaint signal on `CustomPaint(repaint:)` — **zero** 60fps `setState()` full-tree rebuilds.
- Draw subtle geometric triangulation/spiderweb links between nearby nodes (`distance < 142px` desktop / `112px` mobile, resting opacity `0.115` desktop / `0.08` mobile, gently energizing near desktop pointer motion only).
- Apply smooth spring-damper cursor repulsion (`radius ≈ 155px`) on desktop and respect `MediaQuery.disableAnimations` (static calm positions when reduced motion is enabled).
- **Crucial:** Never draw an opaque or glowing blob circle stuck to the mouse cursor itself.

---

#### 5. Page Architecture & Asymmetric Bento Layouts
1. **Public Entry Flow (`Home` → `About` → `Auth`):**
   - **Sticky Top Navbar:** Custom brand mark + wordmark on left; `Home`, `About`, `Credits` (opens attribution modal), `Sign In`, and `Get Started` on right (collapsing secondary links cleanly below `680px`).
   - **6:6 Split Hero:** Left side holds a soft pill tag, bold headline, plain-language value proposition, prominent primary CTA (`Get Started` / `Launch Studio`) + understated secondary button (`Learn More`), and a 3-stat strip. Right side features an interactive **Before / After Real Visual Comparison Slider** (or interactive product preview matching `<PROJECT_DOMAIN>`, `AspectRatio 4:3`, smooth intro sweep on first load, tactile `< >` circular handle, `Original` vs `Processed / AI Output` chips).
   - **Asymmetric Bento Section Below Hero:** Varied proportions (`7:5` tall 3-step guide + unequal vertical stack on row 1; inverted `5:7` split on row 2; `12-col` full-width CTA banner on row 3). Reflows cleanly to 2-column pairs on tablets and a single-column stack on mobile.
2. **8-Section Interactive `About` Monograph:**
   - **Navigation:** Use a **centered sticky top horizontal editorial underline tab bar** (auto-scrolling to keep the active tab centered as the user scrolls) — **never** use numbered `[ 01 Title ]` pill buttons or a floating secondary index box on the left side.
   - **Sections:** (01) Introduction, (02) Motivation + interactive slider simulator, (03) 3-Pillar Methodology, (04) Interactive 6-Stage Pipeline stepper, (05) Feature Engineering with expandable details, (06) Evaluation + interactive regime tabs, (07) 3-Layer Tech Stack, (08) Dedicated understated Developer section + expandable/modal external dataset & paper license attribution (`CC BY 4.0`, with 1-click clipboard copy).
3. **Adaptive Authenticated Shell:**
   - **Desktop (`>= 860px`):** Collapsible left sidebar (`256px` expanded ↔ `76px` icon-only rail with tooltips), live badge count on the active queue route, current unit status pill, user profile card, and a **direct `Sign Out` button right at the bottom of the left sidebar** (in both expanded and collapsed modes).
   - **Adaptive Shell Breakpoints (`LayoutBuilder`):** `< 600px` bottom navigation bar, `600px–1200px` collapsed icon rail, `> 1200px` collapsible full sidebar (`maxWidth: 1200px` centered content).
   - **Above-the-Fold Mobile Workspace Rule:** Top desktop workspaces (`>= 760px`) with 4 clickable summary KPI cards + `Options`, **but on mobile (`< 760px`) collapse them into a single compact session control pill bar** + horizontal live queue switcher so the primary Camera/Upload/Active Stage sits immediately above the fold, with secondary checklists/samples collapsible below.
   - **Mobile Stat Card & Segmented Control Rules:** Never cram 3 stat cards into one horizontal row on `< 560px` screens (use a `2 + 1` grid fallback and allow 2-line card headers so titles never truncate). Wrap `CupertinoSlidingSegmentedControl` labels in `FittedBox(fit: BoxFit.scaleDown)` with balanced concise copy (`AI Overlay` vs `Original Photo`).

---

#### 6. Unified Inline-Accordion Batch Queue, Preemption, Live Parameter Switching & Unit Conversion
- **Unified Non-Blocking Queue Workspace (Zero Split-Brain Between Top & Bottom):**
  - Place a single compact intake & defaults bar at the top (`Choose Files` · `Camera` · `Sample Items` bottom sheet · `Tips` bottom sheet + default preset chips).
  - **Mobile/Tablet (`< 920px`):** Render **one unified inline-accordion queue** immediately below—item confirmation, previews, parameter tweaks, and results expand **directly inside each item's queue row** rather than splitting an "Active Stage" up top from a buried "Queue" at the bottom.
  - **Desktop (`>= 920px`):** Use a `5:7` master-detail split with the reorderable queue on the left and the selected item's inspector on the right.
  - Include live **Queue Filter Tabs** (`All (N)`, `Confirm (N)`, `In Line (N)`, `Done (N)`) plus **`Confirm All`** and **`Retry Failed`** batch controls.
  - Run fast pre-checks (`< 0.5s`) immediately; dispatch heavy background jobs **strictly one-at-a-time sequentially** so queued items never sit on open HTTP receive timeouts.
  - **Visual Order Matches Execution Order + Full Preemption (`⚡ Now`):** Sort the queue list top-to-bottom in exact execution order (`Calculating` → `#1 Next`, `#2`… → `Confirm` → `Retry` → `Done`). Include **`↑` / `↓`** step reordering plus an instant **`⚡ Now` preemption button** on waiting items that cooperatively pauses an in-flight slow calculation back into `#1 Next` and runs the urgent item immediately.
- **Self-Explanatory Live In-Memory Parameter Switching (Zero Re-Upload):**
  - Label preset chips with their real-world meaning (e.g., `4.4 cm · Sample` vs `20.0 cm · Field`), render an active checkmark (`✓`) + border, and include a 1-line helper caption so users immediately understand what each option does and can recalculate in memory without re-uploading.
- **Automatic Unit / Format Conversion (where applicable):**
  - Store canonical base values in the database/API, and let users select their preferred regional or international display units/formats in **Settings**, converting all outputs, charts, averages, and inputs automatically across the UI.

---

#### 7. Authentication, Herd Analytics Charts & Brand Asset Polish
- **Auth Screen:** Centered `420px` card with `← Back`, `Sign In | Create Account` segmented toggle, show/hide password eye buttons, a 4-bar live `PasswordStrengthMeter` (`8+ chars`, `Uppercase`, `Number`, `Symbol`), and a collapsible `Server URL` connection tester for mobile Wi-Fi setup.
- **Single-Entity Growth Spotlight Charts (Never Mix Unrelated Entities on One Line):** On management dashboards, never plot interspersed records from different entities/animals on a single time-series curve; instead, provide a **Growth Spotlight card** with quick horizontal entity-switcher pills, optional dashed target-goal reference lines, secondary ground-truth checkup ring markers, and clean start/end date labels, paired with filter chips (`Active`, `Needs Checkup`, `Target Met`, `Archived`) and 1-tap CSV report export.
- **Custom Brand Assets:** Remove exterior white backgrounds from custom logos via corner flood-fill (preserving enclosed white shapes inside dark outlines) to generate crisp transparent RGBA marks (`512×512`), Web favicons/PWA maskable icons, HTML boot-loader branding, and Android `mipmap-*` launcher icons.
```
