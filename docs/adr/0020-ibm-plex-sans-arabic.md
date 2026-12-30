# 0020 — IBM Plex Sans Arabic replaces Cairo

Date: 2026-12-30 · Status: accepted (owner decision)

## Context
The approved demo of the clinic app (`clinicsapp.html`) is the reference
for the interface. It draws every text in IBM Plex Sans Arabic. The app
used Cairo (plan §3, approved 2026-12-05). The owner decided the app
follows the demo, font included (`docs/DEMO_ALIGNMENT_STATUS.md`, د١).

## Decision
- IBM Plex Sans Arabic (Regular, Medium, SemiBold) is bundled in
  `assets/fonts` with its SIL OFL licence. Cairo and its licence are
  removed.
- The eight type tokens keep their sizes, weights (400/500/600) and line
  height (1.45). Only the family changes.
- `AppTextStyles.cairo()` is renamed `AppTextStyles.standard()`, so the
  name does not tie the factory to one family.
- google_fonts still never fetches at runtime; it finds the files in
  `assets/fonts` by their family-and-weight names.

## Consequences
- Every screen's text changes shape. The platform goldens are updated in
  the same commit. CI goldens draw text as blocks and are not affected.
- Line height and glyph widths differ from Cairo, so `testLayouts`
  (ar/en × 320/390/430 × 100%/130%) is the check that nothing overflows.
- `CLAUDE.md` and `docs/ARCHITECTURE.md` name the new family.
