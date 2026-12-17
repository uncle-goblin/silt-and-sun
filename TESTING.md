# Silt & Sun testing and acceptance

Development and validation execution are paused. This docs-only handoff did not run the game, rebuild it, run tests, change gameplay files, or deploy anything. Browser execution, device playtesting and runtime acceptance remain deferred until separately authorized. Use local, no-cost tools only; no hosted Actions or Codespaces.

## Evidence at the transfer

- Prototype 06's historical handoff reports 55 Node tests, bundle and JS checks and a five-target logical route with 360-angle atlas sampling; that evidence is not a live browser test of Expedition 09.
- Expedition 08 source import/hash and static syntax checks were reported in the originating chat. Expedition 09 received a static check and authored motion regression fixtures; do not assume the latest full suite, slot tests or motion tests ran. Search [HANDOFF.md](HANDOFF.md) for exact provenance.
- Remaining risk includes forced/reduced motion, interaction during movement, touch and keyboard behavior, browser storage isolation per origin/path, save corruption and import, wall/sprite occlusion, renderer performance and final leg animation.

## Local commands for future authorized verification

1. Confirm `git status --short` and `git rev-parse HEAD`. Reassemble using [README.md](README.md); examine output diffs and ensure earlier historical pages remain reproducible. Use Node.js 22 or newer recommended (built-in `node:test`; no npm install). Key module checks: `node --check src/dungeon.js`, `node --check src/motion.js` and `node --check src/slots.js`.
2. Run the exact root-level unit list after tests are explicitly authorized; explicit paths avoid shell wildcard differences:

   `node --test tests/architecture.test.cjs tests/dungeon.test.cjs tests/explore.test.cjs tests/motion.test.cjs tests/renderer.test.cjs tests/room.test.cjs tests/slots.test.cjs upgrade/p07-core.test.cjs`

   Optional historical P06 atlas-alpha route audit uses Pillow and Node: `python3 -X utf8 -B tools/audit_p06.py` (Windows: `py -3 -X utf8 -B tools/audit_p06.py`). Pillow is not required to assemble the game; skip and report this optional audit if the local dependency is absent rather than starting a hosted test. Historical Python bundle checkers may expect older entry-point names; read them before use.
3. For Expedition 10 fixtures cover read in correct angle/near range, rejection outside angle/range or through occlusion, no duplicate reward, prior main-route equivalence, and decoding old slot/export data. Verify results do not depend on the idle or interpolation phase.

## Browser checklist, postponed

Open the rebuilt offline `index.html`. Confirm the main vault route without an optional secret; then discover the secret from its clue using each renderer, including reduced motion and touch. Export/import a legacy save, load Slots 1–3 and autosave, and check storage behavior after reopening. Exercise keyboard focus, routes, doorway/backtracking and an obscured interaction. Compare renderer results and measurements on named desktop/mobile browsers. Record build SHA, device/browser, actions and results; do not infer release readiness from static checks.
