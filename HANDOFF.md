# Checkpoint 02 · Expedition 08

Recovered Library Prototype 06 (SHA256 35b9a29683c9aa49741c20fa157b0aa0a84897a1db576ba27f2927c02d5059a2) and 07 upgrade (b332c266935f8f30e4ee755787e2db58c3cce966d75ee529b6bcfd6f9c1094bd). P06-HANDOFF.md and P06.md are historical. Build script now targets index-p06.html. Rebuilt P06 equals supplied index. All 23 upgrade anchors matched and P07 equals standalone patch output. Seven atlases retained. P08 adds manual slots and optional autosave. No deployment or browser acceptance. Regression fixtures including tests/slots.test.cjs await execution. Historical audits may reference the prior index name.

Next implement interpolated explorer movement with interaction safeguards, keeping grid movement authoritative. Later compare layer sorting and object fallback for visual quality, memory and frame cost on desktop and mobile. Wall occlusion remains approximate.

## Checkpoint 03 · Expedition 09

Motion and walking modules are inserted by tools/assemble.py after the P07 and P08 edits. Each legal step commits immediately, then the view interpolates over 145 ms. Both renderers reproject the fractional grid position. Layer mode adds upper-body sway and idle breathing with anchored feet. Inspection uses neutral layers so idle phase cannot change clues. No articulated leg frames yet. Motion fixtures and browser verification are pending. Next add a rotation-dependent optional puzzle and verify persistence compatibility statically.


## Checkpoint 04 · Expedition 10

The Amber Court pillar now offers a three-view optional scarab brooch. The assembler inserts src/dial.js into the dungeon factory. Both renderers use the same inspection path and reach check. Rotation alone leaves state unchanged. The v1 codec omits secrets.dial at zero and accepts integer progress through three. Older builds can discard the new field on resave. P06 and P07 remain historical. The selected pillar shows three progress arcs, with journal text as the accessible equivalent.

Static checks only. tests/dial.test.cjs targets the assembled rules. Fixtures, browser acceptance and visual checks of arc visibility remain pending. Next add a hidden passage linking the court and gallery after discovery, preserving normal door and seal requirements.

## Checkpoint 05 · Expedition 11

Completing the scarab reveals reciprocal east/west passages between court and gallery. Door controls, map, wall gaps and transitions use the dynamic room definition. Save validation accepts either legitimate gallery entrance; vault requirements are unchanged. Static anchor checks completed; passage fixtures and browser acceptance pending. Next: improve doorway discovery feedback and accessibility.

## Checkpoint 06 · Expedition 12

The prior consistency check falsely flagged the old reward text because it was a prefix of the replacement. Discovery now explicitly directs players to the east wall and map; map tile accessible labels name their destination. Added journal regression fixture. Static replacement checks only; runtime and browser tests deferred. Next: improve optional treasure inventory and journal organization.

## Expedition 13

Journal separates progression clues from four individually tracked treasures. Inventory is derived from existing flags, requiring no save migration. Regression fixture added; runtime deferred. Next: completion summary and exploration goals.

## Expedition 14 · Expedition summary

The journal shows the current objective, chambers visited, and treasures recovered, with a clear completion state when the Sunstone is recovered. Optional treasure completion remains separate. The summary is calculated from existing state after ordinary play, load, import or reset and does not store another progress field. No save migration, art change or live deployment.

For the Godot port, preserve the pure summary input/output boundary: room visits, both rubbing flags, linked-seal status, main treasure and optional rewards in; counts, objective and completion flags out. Keep camera, scene nodes and UI strings outside persisted progression. Next: freeze equivalent movement, doorway, view-gated interaction and save fixtures for the first Godot greybox. Establish local/browser acceptance before calling the browser slice complete.

Verification: local Node executed five new progress fixtures and five existing inventory, scarab, save-codec and passage checks against the generated game scripts; all 10 passed. All inline scripts and the Python assembler parsed. Image payloads were omitted only in the test input because Node did not render them. Browser, art and device acceptance pending.

## Godot port parity v1

Frozen two engine-neutral scenario traces covering an ordinary three-room Sunstone clear and a scarab/shortcut/keepsake route. The current assembled browser rules passed both traces locally in Node (37 commands including movement, invalid inputs, repeat interactions, and v1 save round trips). Real atlas metadata was used with a clear line-of-sight adapter; browser appearance, native rendering and Godot execution remain unverified. See [the parity contract](docs/GODOT_PORT.md). Next: implement separate scene-independent GDScript rules, feed them the same scenario JSON, then wire a greybox scene.

## Godot navigation foundation

Added a standalone Godot 4 rules project for movement, deterministic routes, collision, room transfers, and inspection guards, with no scenes or graphical dependencies. Two local Node reference checks passed: the exported geometry matches the browser engine and browser movement/door/guard behavior matches the authored Godot harness expectations. The GDScript and its 20 assertions were not executed. Next port actual puzzle effects and v1 saves, then run the complete shared scenarios and build a greybox.

## Godot puzzle commands

Added scene-independent GDScript effects for both rubbings, three scarab marks, seal validation, both keepsakes and the Sunstone ending, with copy-on-write state and an explicit renderer-provided occlusion boundary. Added a native runner that reads the shared scenario JSON and is authored to exercise 34 of 37 commands; it explicitly skips the three v1 codec round trips instead of simulating them. Compared effect order, result codes and angle constants against the browser rules and atlas metadata. The unchanged browser reference previously passed both traces; GDScript and the new runner were not executed. Next: implement strict v1 codec, then native fixture execution and Greybox integration.

## Godot browser v1 save parity

Ported the file-free v1 codec with bounded input, canonical visit keys, portal/progression witnesses, independent angle and facing, and fail-closed decoding. The native runner now includes all 37 shared commands, four browser-generated golden saves and malformed/contradictory input checks. The browser reference produced and verified those four payloads; native GDScript execution remains pending. Next gate is local Godot parity, then a scene using the native rules. No native storage, rendering, or browser gameplay changes.

## Godot Sunstone greybox candidate

The separate Godot project now has a main scene with a north-up interactive board, routes and doorway controls, camera-angle inspection, main and optional puzzle interactions, a six-mark seal form, an objective journal, and a Sunstone ending. UI calls the existing native rule code; browser files and save behavior are unchanged. This is source-only: actual Godot import, both headless runners and a full graphical playthrough remain pending. No sprite occlusion or native save UI. Verify all three before final graphics.

## Godot portable save controls

Connected the greybox to the existing v1 codec with explicit copy/paste import/export. Failed imports leave the live expedition, inspection angle, and paste box intact. Successful imports restore the canonical state and clear only transient seal form fields. No file writes, slot storage, autosave, browser changes or engine run. Added a scene-level test using the real UI signals and two browser golden imports plus a failed load. The native acceptance gate now includes that check.

## Godot click-to-approach target affordance

Named props in the greybox board are now actionable even when their center cells cannot be walked on. Clicking one selects it and routes to inspection range, with a text marker and reach guidance; only explicit Inspect records the clue. The browser prototype and native puzzle state rules are unchanged. Static wiring checks cover the split between floor and target actions. A real scene-signal test is authored but unrun.

## Godot inspection compass

Added a reusable art-free compass and named heading picker to make the inspection view distinct from the fixed north-up movement board. The widget observes view state only. Direct picks and Q/E update the existing view angle, not actor facing, world geometry, or save schema. Imported intermediate angles keep their exact values. Static wiring checked; a real scene-signal test is authored but unrun. No renderer occlusion, web changes or deployment.

## Godot source atlas preview

Connected the selected-object panel to existing, tracked atlas PNG-and-metadata pairs. The reusable Godot widget composites actual layers and follows inspection angle; clue previews stay hidden until recorded. Missing files fall back to text and cannot block domain commands. No new artwork/duplicates, browser changes, save changes, renderer occlusion or deployment. Authored a native scene-signal/image decode test; no Godot run. Next: verify the native scene visually, then use the same atlas layer data to prototype real room rendering independently of the puzzle engine.

## Godot controller-only tomb route

Added explicit Xbox-style button bindings and a controller command path for movement, object and door selection, view rotation, journal, six-mark seal editing and vault completion. The dispatch calls the same movement, inspection, seal and door functions as keyboard/mouse. The controller journal suppresses pad movement while open; canceling seal entry leaves progression unchanged. Added an authored scene test from spawn to Sunstone using controller events. Static mapping and wiring verified; neither native runner nor console export was executed. Next: physical-controller acceptance and contrast/TV readability, then analog/repeat and platform packaging checks. No browser, Site, workflow or paid-service changes.

## Godot controller-reachable offline checkpoint

Added a separate one-slot manual checkpoint using the v1 codec and `user://`. Controller journal X/Y request save/resume, A confirms, B cancels. Saves stage and decode first, retain and verify the prior valid primary as backup, then install and read back the new file. Invalid input and pre-install failures do not overwrite the primary; failed loads cannot replace active progress or pasted JSON. Startup, restart and portable import do not write the checkpoint. Static wiring/order reviewed; authored a cache-isolated native runner for controller save/resume, stage failure and corrupt-primary recovery. No Godot runtime, Xbox durability, CI, browser or deployment changes.

## Godot 16:9 title-safe feedback

Switched the greybox to a 1280 × 720 design canvas with 64 px side and 36 px top/bottom margins. The controller status/action strip is outside scrolling, with modes for exploration, seal editing and journal/checkpoint confirmation. Opening the pad journal swaps the central view while retaining the same actions and save behavior. Static layout/wiring checked; authored a fixed 720p scene fixture to verify safe bounds, scroll independence, and journal transitions. No Godot/physical TV runtime, browser/Site, deployment or input mapping changes.

## Native Sunstone expedition ending and replay

Added a clear goal on the existing direct-start board and a persistent finish prompt when the Sunstone is recovered. Menu opens the completed journal, with optional treasure counts and a confirmation-gated replay. LB/A replays, B/Menu cancels, and mouse can use Replay expedition on the board. No new startup scene, gameplay rule, save schema, local write, art palette, browser change or deployment. Extended the controller-only scene fixture from spawn to ending, replay cancel and fresh start. All ten wiring check groups passed against pinned source and tracked atlas headers using a V8 assertion/filesystem shim. Engine and physical-controller acceptance for this increment remain pending.
