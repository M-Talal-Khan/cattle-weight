# Master UI & Frontend Design Prompt Reference (KiloMoo)

> **Purpose:** Reusable master prompt & design-system specification capturing the exact UI/UX architecture of **KiloMoo** — clean borderless tonal cards, dual **Clean Light** & **Warm Charcoal Dark** themes, friendly human copy on main pages, interactive before/after photo slider, filterable bounded batch queue, and automatic multi-unit conversion.

---

## Copy-Pasteable Master Frontend Prompt

```markdown
### Master UI & Product Design Specification

1. **Human-Centered Copy & Information Hierarchy:**
   - Use plain, friendly, everyday language on the Landing page, Dashboard, Studio, and Settings (e.g., "Photo Queue", "Needs Check", "Waiting in line", "Three Easy Steps").
   - Keep deep academic equations, ML acronyms, and benchmark tables strictly inside the dedicated **About** page so casual users never feel overwhelmed while examiners still have full technical depth.

2. **Borderless Tonal Surfaces (No AI Wireframe Outlines):**
   - **Never** wrap every card in glowing 1px borders, neon top bars, or robotic `01 // MODULE` labels.
   - Define hierarchy via **tonal surface contrast + soft natural elevation shadows**:
     - **Clean Light Mode (Default):** Canvas `#F4F6FA`, Recessed Wells `#EEF2F7`, Pure White Cards `#FFFFFF` (`BoxShadow: 0 8px 28px rgba(15,23,42,0.045)`), Primary Ink `#0F172A`, Secondary `#475569`, Accent `#2563EB`.
     - **Warm Charcoal Dark Mode:** Canvas `#141518`, Recessed Wells `#191B1F`, Solid Cards `#1F2228` (`BoxShadow: 0 8px 24px rgba(0,0,0,0.22)`), Hover/Elevated `#282C34`, Primary Ink `#F3F4F6`, Secondary `#A6ADBA`, Studio Blue Accent `#4F8EF7`.

3. **Hero & Asymmetric Bento Layout:**
   - Pair a clear value proposition and 2-button CTA hierarchy on the left with a real **Before / After Draggable Image Comparison Slider** on the right (real photograph vs. real model segmentation & marker overlay).
   - Use spacious `1320px` containers, `24–28px` gutters, `30px` card padding, and generous `80–92px` vertical breathing room between sections.

4. **Filterable Bounded Photo Queue & Live Recalculation:**
   - Keep multi-upload queues inside a bounded `450px` scrollable container with live filter pills (`All`, `Needs Check`, `Working`, `Done`) so queuing 10–50 items never elongates the webpage.
   - Allow per-photo parameter switching (`4.4 cm` ↔ `20.0 cm` ↔ custom) directly in memory without re-uploading, and convert metric `kg` predictions automatically into the user's preferred unit (`kg`, `lb`, `Maund / 40 kg`, `st`, `q`).
```
