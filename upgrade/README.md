# Silt & Sun — Prototype 07: Expedition refinement

Status: **unapplied source upgrade**. Based on the indexed Prototype 06 Architectural Chambers HTML (1,938,603 bytes reported). The original raw HTML was unavailable. The upgrade is not a replacement game or a verified build. Do not apply to Prototype 01–05 or later modified versions without reviewing anchors. No browser or gameplay tests were run; the original live build is unchanged.

## What this checkpoint adds

- Compact alpha-only atlas masks (one byte per pixel instead of retaining four); precomputed projection transforms and transparent-slice skipping; trimmed sprite slices keep one pixel of padding to limit filtering artifacts. Existing height-layer sort and opacity threshold remain unchanged. Original object-order fallback remains available.
- Economy / Balanced / High rendering quality, limiting device pixel ratio to 1 / 1.5 / 2. Balanced is the new default. Economy also disables decorative floor inlays. These settings do not affect game rules, camera angle, or save data.
- Decorative inset tile borders and geometric stone inlays, using each chamber's existing palette. No newly claimed hand-painted assets.
- Clickable north-up map with reachable-tile routing, labeled controls and survey progress calculated by traversing the actual movement graph. Impossible blocked tiles no longer count toward the survey target. This is an optional exploration objective, not a requirement to finish the dungeon.
- Enter uses an adjacent-in-position doorway (when standing on its tile) or inspects the selected object; Space inspects and Escape cancels walking. Native focused button activation remains intact.
- All seven existing atlas payloads, rooms, puzzles, keepsakes, original object-order fallback, save version and localStorage key are intended to be retained. No new dependencies at game runtime.

## Apply later (not required now)

1. Extract this ZIP and locate the existing Prototype 06 `index.html` from your earlier project delivery.
2. From the extracted upgrade directory run `python apply_p07.py "C:/path/to/Prototype06/index.html"` (on macOS/Linux, `python3` may be the command). Optionally use `-o /path/to/new.html`.
3. This creates `index-p07.html` beside the original. All replacement anchors must match exactly once; it refuses a different source version, duplicate anchors, or an existing output. It does not edit the input.
4. When you are ready for playtesting, open the generated HTML in Chrome. There is no build server, npm install, Godot, network access or hosting requirement. Continue using the existing P06 separately if the patch refuses.

## Verification status and acceptance backlog

- Syntax-only checks for the standalone JS, test fixture and Python patcher are documented in the handoff. Neither the actual P06 HTML patch application nor its generated JS has been verified against raw source. The seven regression fixtures have not been executed. No performance benchmarks were taken.
- Future: run `node --test p07-core.test.cjs` (optional local Node, no packages). Apply patch to exact P06 file and check generated inline scripts with `node --check` after extraction.
- Future: verify main route, both rubbings, seal, treasure and optional keepsakes at multiple viewing angles; map routes, locked door, reachable count, keyboard shortcuts and focus, dragging and touch input; old P06 save codes, reset, manual saves, portable restore; compare layer mode against object mode; all three quality levels on desktop and mobile. In particular, check trimmed sprite edges at arbitrary rotation and fractional DPR, and exact alpha hit testing on borders. No frame-rate claim until measured.
- Integration limitation: prior lab and ZIP contents were not recoverable as bytes. Only the indexed main HTML was targeted; no changes to the comparison lab or earlier builds.

Next independent work: author reusable asset-atlas tooling and additional chamber puzzle content as separate modules, followed by integration when the exact baseline is available. Browser acceptance remains deferred at the owner's request.
