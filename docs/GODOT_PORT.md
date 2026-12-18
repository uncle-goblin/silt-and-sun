# Godot port · Browser parity contract v1

Use the browser rules as the reference for the first Godot greybox. Reuse the two scenario traces in [fixtures/godot-port-v1.json](../fixtures/godot-port-v1.json) unchanged in a future headless GDScript runner. The JavaScript tests run them against the built `index.html` rather than the historical loose scripts. The fixture is spoiler data for developers, not player-facing help.

## Core boundary
- A session contains integer grid position, current room, facing, both rubbings, linked-seal flag, Sunstone flag, independent optional rewards, and unique per-room visit history. Camera rotation is separate from movement facing. Save v1 already stores both, in different fields.
- Use integer `(x,y)` from -4 through +4; permit only adjacent cardinal steps and reject prop collisions. Queued walks resolve as individual steps. Port the stable north/east/south/west BFS tie-break order, not a different navigation shape.
- Door commands resolve by authored ID in the current room. A locked or too-distant door leaves state unchanged. Entering commits the reciprocal arrival tile and records the visit. The optional court/gallery passage does not unlock the vault.
- Inspection first checks visibility and proximity, then angle and occlusion. The fixture simulates a clear line of sight; port the renderer's occlusion query as an adapter. Do not infer visual correctness from these tests. The scarab counts only the next correct angle; completion opens both shortcut mouths.
- Seal submission requires the correct marks from both rubbings and proximity to the gallery seal. The first Sunstone interaction finishes the main expedition even when any optional treasure is missing.
- Keep scoring and progression in pure rules, not scene nodes. Load validates before replacing live state. Preserve the existing v1 browser codec; a native save/export migration is a separate testable task.
- Use [the built room configuration](../tools/assemble.py) and the shipped room/atlas source as the authority for geometry and angles. Use Godot placeholder props for parity first; preserve art angles, pivots and visible silhouette during the graphical pass.

## Fixture command mapping
Each scenario starts from reset. `step` targets one tile; `route` checks reachability without moving; `walk` applies all returned steps; `enter` and `inspect` verify stable outcome codes; `submit` verifies unchanged/advanced state; `roundtrip` encodes and decodes a v1 save and checks exact state preservation plus normalized angle. `expect` is a subset to compare after the command. A rejection must not mutate live state or visits.

Run the browser reference harness after assembly: `node --test tests/godot-port.test.cjs`. Next implement scene-independent GDScript command handling and run the same traces headlessly before creating final Godot graphics. Passing this reference harness is not Godot runtime approval.

The movement slice now exists in [godot_port](../godot_port/README.md), with an authored headless runner. Native execution is still pending; the full JSON traces still require the puzzle and save commands.

The [Godot rules project](../godot_port/README.md) now has deterministic puzzle commands and a second runner consuming the same fixture. The runner now includes all three v1 save round trips and four golden browser payloads. It is authored but unrun. Full visual occlusion and actual Godot runtime execution remain pending.

The native project now boots into an untextured three-room scene candidate that calls the same domain rules used by the parity runners. View is logical, the board stays north-up, and the renderer has no occlusion adapter yet. Local Godot command checks and one complete manual run remain the acceptance gate before changing art.

The greybox exposes explicit v1 JSON import/export using the shared codec, without creating local slots or writing files. Invalid imports leave the active state and portable text intact. A separate native scene check exercises the actual UI signals; it is authored but unrun.
