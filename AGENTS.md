# Silt & Sun development rules

Read this file every session. **Development is paused.** A handoff, repository setup, or opening a chat/task is not permission to implement, run tests, or deploy. Begin gameplay only after Elim explicitly resumes this game. Read [HANDOFF.md](HANDOFF.md) to confirm the exact baseline, [GAME_DESIGN.md](GAME_DESIGN.md) for design decisions, [ROADMAP.md](ROADMAP.md) for scope and [TESTING.md](TESTING.md) for verification gates. [README.md](README.md) describes entry points and setup.

## Build and collaboration rules

- GitHub is authoritative now that the Prototype 06/07 import is complete. Preserve earlier browser prototypes and versioned test fixtures. Do not re-import old ZIPs over newer source. The historic archive provenance is in [HANDOFF.md](HANDOFF.md).
- Browser-only, original isometric archaeological puzzles: no combat, enemies or countdown. Gameplay first; plot is deferred. Build a polished vertical slice before expanding content. Keep rendering independent of puzzle state; use reusable data-driven puzzle definitions, persistence and room transitions.
- Evaluate high-quality sprite stacking against simpler render paths with identical artwork and camera angles. Prefer detailed, authored contours and materials over a blocky voxel appearance; retain a fallback and record limitations without unmeasured performance claims.
- Edit source modules and the assembler, not only the generated playable bundle. Preserve offline operation, keyboard/touch control, reduced motion, and prior save compatibility. Keep changes narrowly scoped and reversible.
- GitHub Free only. No paid services, hosted Actions, Codespaces, hosted tests, auto-workflows or deployment. Do not create or enable CI. If a future workflow is explicitly requested, it must be manual-only. Document trigger safety before any remote write. Use `[skip ci]` as defense in depth, never as a substitute for checking triggers.
- Static verification and regression fixtures are required for future gameplay changes. Browser execution, manual playtesting and runtime acceptance are deferred until explicitly authorized. Never report unrun checks as passing.
