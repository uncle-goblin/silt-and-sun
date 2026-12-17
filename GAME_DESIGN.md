# Silt & Sun game design

An original, single-player, browser-only isometric treasure hunt. Explore interconnected archaeological chambers, turn the camera to read inscriptions and see behind artifacts, assemble clues, solve environmental mechanisms, and discover a substantial treasure. There are no enemies, weapons, combat, timers, or fail-pressure. Plot development is out of scope during the gameplay-first phase. Use original locations, characters, visual designs and assets; genre inspirations are not assets to copy.

## Core loop and established direction

1. Enter a chamber, navigate its walkable grid and study its landmarks and map.
2. Rotate the camera, approach a prop, inspect an angle-sensitive clue or collect a rubbing; use the journal to retain evidence.
3. Combine observations to unlock a mechanism or doorway. Optional clues can reveal hidden keepsakes and, later, secret chambers.
4. Reach the vault; preserve progress through exportable codes, save slots and opt-in autosave. Optional finds must not block the main route.

Current vertical slice: Amber Court, Jade Gallery and Sunstone Vault, with puzzles, keepsakes, linked doors, map and journal. A distinctive mechanic is that visibility and clue readability change with the camera rather than operating as a cosmetic camera control. Use redundant, non-color-only feedback and understandable near/blocked/unseen outcomes. Keep puzzle truth in logical state, separate from projection, idle animation, path interpolation and render quality. Preserve keyboard/touch access and reduced motion.

## Art and renderer experiment

Keep authored, detailed silhouettes, material edges and layer shading; avoid a visibly blocky voxel look by default. Compare sprite layering with the existing simpler object-order fallback using the same camera, props and target. Assess contour continuity, occlusion and clue legibility, rotation artifacts, memory/frame cost, touch usability and savings from the fallback. Name visual findings and tested devices explicitly. Prop/wall ordering and existing atlas art are provisional; share reusable technique with other projects only after evidence supports it.

The larger-game scope is proposed, not promised: [ROADMAP.md](ROADMAP.md). Current implementation and next checkpoint: [HANDOFF.md](HANDOFF.md).
