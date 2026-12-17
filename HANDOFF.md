# Silt & Sun handoff

**Paused by Elim.** This transfer prepares a fresh working context only; wait for explicit permission to resume development. Match the checkout to the gameplay baseline below before editing. The project is a browser-only puzzle adventure; Godot is not part of its workflow.

## Verified source of truth

- Repository: [uncle-goblin/silt-and-sun](https://github.com/uncle-goblin/silt-and-sun), private. Gameplay branch `main`, verified baseline [`96bb207e276842f1bbffb53a36ea5622a105811f`](https://github.com/uncle-goblin/silt-and-sun/commit/96bb207e276842f1bbffb53a36ea5622a105811f), Expedition 09. The separate `codex/handoff` branch adds the transfer documents without moving `main`. If either ref has moved, verify its lineage and latest checkout before editing instead of resetting.
- Expedition 08 commit [`6283a31`](https://github.com/uncle-goblin/silt-and-sun/commit/6283a31c7a3b6a53894edd060d52230d52dd2b15) integrated the complete Prototype 06 source and all 23 Prototype 07 upgrade anchors; the old ZIP request is resolved. The original hosted prototype is a separate earlier build, not a deployment of Expedition 09.
- [Project](https://chatgpt.com/g/g-p-6b23f6acaa448191a22e1be3e9b44e61/project), [gameplay progress conversation](https://chatgpt.com/c/6b243f65-ded4-83ea-bf00-a43361911cea), [verified Instant access check](https://chatgpt.com/c/6b2443ac-aa9c-83ea-8dd0-1cd9a88132ca). The Instant chat's earlier request for v0.1 source was superseded by the verified GitHub handoff read. Do not rebuild or import v0.1 as a fix.
- `index.html` is the current offline game. Start with [README.md](README.md) for assembly, [TESTING.md](TESTING.md) for evidence and [ROADMAP.md](ROADMAP.md) for sequencing.

## First checkpoint after explicit resume only: Expedition 10

Add **one optional rotation-dependent secret puzzle** to the linked dungeon. Reuse existing rendering and data seams. Give the player an in-world clue that names or illustrates the viewpoint, a reliable discovery window and a non-color-only confirmation. The secret must not be required for the existing main treasure route. Ensure repeated input cannot duplicate the reward, that leaving/re-entering behaves consistently, that movement animation cannot change an inspection result, and that both renderer modes and reduced-motion behavior stay usable. Author deterministic fixtures for the angle boundary, obscured and out-of-range attempts, repeat discovery and legacy save-code/slot behavior. Preserve existing main-route state, Slot 1 key and v1 save compatibility; if new fields are necessary, explicitly default legacy input rather than invalidate it. Review the diff and report checks accurately. Do not launch browser testing or publish.

## Prior checkpoint notes (historical)

### Checkpoint 02 · Expedition 08

Recovered Library Prototype 06 (SHA256 35b9a29683c9aa49741c20fa157b0aa0a84897a1db576ba27f2927c02d5059a2) and 07 upgrade (b332c266935f8f30e4ee755787e2db58c3cce966d75ee529b6bcfd6f9c1094bd). P06-HANDOFF.md and P06.md are historical. Build script now targets index-p06.html. Rebuilt P06 equals supplied index. All 23 upgrade anchors matched and P07 equals standalone patch output. Seven atlases retained. P08 adds manual slots and optional autosave. No deployment or browser acceptance. Regression fixtures including tests/slots.test.cjs await execution. Historical audits may reference the prior index name.

Next implement interpolated explorer movement with interaction safeguards, keeping grid movement authoritative. Later compare layer sorting and object fallback for visual quality, memory and frame cost on desktop and mobile. Wall occlusion remains approximate.

### Checkpoint 03 · Expedition 09

Motion and walking modules are inserted by tools/assemble.py after the P07 and P08 edits. Each legal step commits immediately, then the view interpolates over 145 ms. Both renderers reproject the fractional grid position. Layer mode adds upper-body sway and idle breathing with anchored feet. Inspection uses neutral layers so idle phase cannot change clues. No articulated leg frames yet. Motion fixtures and browser verification are pending. Next add a rotation-dependent optional puzzle and verify persistence compatibility statically.
