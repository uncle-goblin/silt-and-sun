# Silt & Sun · Godot Sunstone greybox

This is the Godot 4 desktop playtest for the three-room Sunstone expedition. Open or import `godot_port/project.godot` and run the main scene when Godot execution is authorized. The root browser `index.html` remains a separate offline build.

- `dungeon_navigation.gd` owns integer movement, stable north/east/south/west routing, camera-relative input, collision, unique visits, doorway traversal, and visibility/proximity guards.
- `dungeon_geometry.json` contains the same three rooms and shortcut geometry as the browser reference. Each prop is `[id,x,y,radius]`; each door is `[id,x,y,destination,arrivalX,arrivalY,locked]`. Tile coordinates are integers and radii are in world units. Future UI may consume the data; the rules do not read disk or mutate caller state.
- View angle is an explicit input, not part of movement state. An inspection guard result of `ready` only means the prop passed visibility and proximity; it does not read a rubbing or award anything.

Reference test, from repository root: `node --test tests/godot-navigation-reference.test.cjs`

Local navigation check:
```sh
godot --headless --path godot_port --script res://tests/navigation_runner.gd
```

The puzzle rules now implement view-dependent rubbings, the optional scarab, linked seal, Sunstone and keepsake award commands, and a fixture-facing progress snapshot. Occlusion is a caller-supplied boolean; actual renderer integration remains outstanding.

Local puzzle check of all 37 commands in the canonical fixture, including the three v1 save round trips:
```sh
godot --headless --path godot_port --script res://tests/puzzle_trace_runner.gd
```

The file-free v1 codec accepts browser imports and emits the same JSON fields. It validates by reconstruction before offering a new state; malformed data returns an error with no replacement state. The fixture runner checks the four browser-generated golden saves and invalid samples. Initial UI must keep its active state on a failed decode. Godot's built-in JSON parser handles syntax; the strict checks here concern the v1 payload and progression. Full sprite occlusion remains outside this slice.


## Verified build and release checks

The Godot 4.8 source-launcher snapshot `4fd1707` passed nine headless scene checks and ten source-wiring checks. The launcher requires an installed Godot; it is not a standalone app. Newer export staging, left-stick movement, and dynamic objectives are not covered by that result. Record the exact commit and package tested.

For a desktop release candidate, run the scene checks at the candidate commit first. A zero exit code alone is not a pass: check the runner summary and look for parse or runtime errors. Then test the actual packaged build in a clean location with no source checkout or sibling `assets` directory. Use a disposable profile so the test does not overwrite a player's existing checkpoint.

| Check | Pass condition |
| --- | --- |
| Clean boot and readability | Amber Court opens directly. Goals, prompts, journal, and seal controls are readable at 1280 × 720 and on the intended display. |
| Physical controller only | Start without mouse or keyboard input. D-pad and deliberate left-stick tilts move one tile at a time; closing a journal with the stick held does not cause a step. |
| Full expedition | Record both rubbings, view the unlocked art, enter the seal marks, and retrieve the Sunstone. The result and current goal agree at every stage. |
| Offline save, quit, resume | Save in Jade Gallery, quit fully, relaunch offline, and resume. Room, tile, view, and rubbing progress match the point saved. |
| Replay and save isolation | Cancel replay once, then confirm replay. The expedition resets, and the old checkpoint still resumes unchanged. |

For Xbox Series S Developer Mode, record a separate result for an actual installed package. Confirm a cold boot offline, controller-only completion, and checkpoint persistence after fully closing and reopening the app. A desktop headless pass, Web export, or wrapper smoke test does not verify those on the console.

## Greybox route

Click a floor tile or walk with WASD/arrows. Pick Amber reliquary, then **Approach selected** and **Inspect selected**. Use the doorway picker to approach and enter Jade Gallery. Rotate the inspection view with Q/E or the view buttons (the map stays north-up); read the Jade rubbing, approach the linked seal, and copy both recorded sequences into the mark inputs. Open and enter the vault, then approach and inspect the Sunstone. The journal confirms the main ending independently of the optional treasure. Buttons remain an alternative when the keyboard focus is in a menu.

No full scene renderer, sprite occlusion, or browser changes.

### Portable saves

Open **Portable save tools**. **Export current** puts v1 JSON in the box for you to copy and keep. Paste a v1 browser/native save and choose **Import pasted save**. Invalid saves leave your room, view, progress, and pasted text untouched. Successful imports reset only transient seal-form inputs. Portable saves do not create files. The manual offline checkpoint below is separate; there is no autosave.

Local portable-save check:

```sh
godot --headless --path godot_port --script res://tests/portable_save_runner.gd
```

### Target selection

Clicking a named object on the board selects it and walks to an available inspection tile, even if the object itself is solid. The selected target has an asterisk, highlight, and reach hint. **Inspect selected** still performs the actual interaction. Unnamed floor tiles continue to route normally. This affects only the native greybox.

Local headless scene check: `godot --headless --path godot_port --script res://tests/target_focus_runner.gd`.

### Inspection compass

The greybox labels the active inspection direction and exact view angle separately from the north-up movement map. Use Q/E or choose one of eight named headings. Imports with an in-between angle keep that value until you turn or choose a heading. The compass uses native vector drawing, not a new asset or a substitute for sprite occlusion.

Local headless scene check: `godot --headless --path godot_port --script res://tests/view_compass_runner.gd`.

### Selected-object art preview

The native greybox loads the existing browser sprite atlases directly from the repository’s sibling `assets` folder. The panel stacks slices bottom-to-top, follows inspection angle and uses each atlas’s own pivot, layer rise and foreshortening. The Amber and Jade image stays hidden until its rubbing has been recorded. Keep the repository folder together when opening Godot; if the source atlas is missing, the board and rules remain usable. This is a standalone art preview, not room rendering, visual occlusion or an export asset pipeline.

Local headless scene check: `godot --headless --path godot_port --script res://tests/relic_art_runner.gd`.

### Controller-first play

This project includes explicit, standard Godot Xbox-style button mappings, independent of keyboard/mouse and default GUI focus. **Tap the D-pad or tilt the left stick** to move one tile. Let the stick return to center before moving again. The seal still uses the D-pad. **X** cycles visible objects; **A** approaches, then inspects. **Y** cycles doorways; **B** approaches, then enters. **LB/RB** rotate the inspection view. **Menu** shows the journal; Menu or B returns to play. At the linked seal, with both rubbings recorded, approach and press A to enter marks. Use D-pad left/right to choose a slot and up/down to choose a mark; A submits, B leaves the entry form. Use the same existing rule paths as keyboard/mouse.

This is a controller-source checkpoint, not an Xbox export or tested console build. Held-input repeat, controller-driven save text entry and platform packaging are outside this slice. The analog step and its journal guard are authored in the controller runner and still need a Godot and physical-controller check. Scripted controller scene check: `godot --headless --path godot_port --script res://tests/controller_tomb_runner.gd`.

### Offline checkpoint

Open **Menu** on the controller, then **X** to request a save or **Y** to request resume. Press **A** to confirm, **B** to cancel. The mouse buttons provide the same actions. One local slot plus its previous valid backup are stored through Godot `user://`; portable JSON remains separate. Starting over and importing portable JSON never write the slot. A failed resume keeps current progress, and a corrupt primary can fall back to the prior valid backup. A suspect file or interrupted write is preserved rather than silently overwritten. Use a portable export before file recovery. This is intended for one running instance at a time.

Local isolated fixture check: `godot --headless --path godot_port --script res://tests/native_checkpoint_runner.gd`. Console storage durability and suspend/resume remain unverified.

### 720p TV layout

The Godot project uses a 1280 × 720 design canvas with title-safe margins. Important status, active controller instructions, seal entry, and checkpoint confirmation live in a pinned strip outside the gameplay scroll. The controller journal temporarily replaces the board instead of pushing prompts out of reach. Existing mouse/keyboard controls remain in the scrollable play panel. This is a source layout, not measured physical TV readability.

Local fixture check: `godot --headless --path godot_port --script res://tests/tv_layout_runner.gd`.

### Finish and replay

The tomb opens directly in Amber Court. The goal above the map and in the journal updates as you record rubbings, open the seal, and reach the Sunstone without revealing any mark answers. Recovering the Sunstone completes the expedition without ending exploration: optional treasures remain available. Press **Menu** to see the result and the treasure count, then **LB**, followed by **A**, to replay. **B** or **Menu** cancels replay and keeps the current expedition. Mouse players can choose **Replay expedition…** on the board and confirm in the results panel, or cancel and choose **Back to expedition**. The new run resets the live expedition only, not the saved offline checkpoint, backup, or exported codes. The controller tomb fixture now checks result, cancel, and confirmed replay on the existing main scene.

### Stage an offline desktop export (opt-in)

From the repository root, run `python3 tools/stage_godot_export.py` (Python 3.10+).
It prints the new temporary project path after checking the six PNG/JSON atlas
pairs. Use `--output-parent` to select another existing folder outside the checkout.
The script only stages files; it does not start Godot or build an export.

The manual equivalent is below. It creates a new temporary Godot project, without
copying project caches, saves, or export credentials and without changing the checkout.
No browser or source-launcher files change.

```sh
(
  set -eu
  stage=$(mktemp -d "${TMPDIR:-/tmp}/silt-sun-export.XXXXXX")
  mkdir "$stage/tomb_assets" "$stage/tests"
  cp godot_port/project.godot godot_port/*.gd godot_port/*.tscn godot_port/dungeon_geometry.json "$stage/"
  cp godot_port/tests/relic_art_runner.gd "$stage/tests/"
  for atlas in companion keepsake pillar relic seal treasure; do
    cp "assets/$atlas-atlas.png" "assets/$atlas-atlas.json" "$stage/tomb_assets/"
  done
  printf '\n[silt_sun]\npackaged_atlases=true\n' >> "$stage/project.godot"
  printf 'Staged project: %s\n' "$stage"
)
```

Open the staged project in Godot 4 and let it import the six PNGs as textures.
Choose **Export all resources in the project** so dynamic texture paths are included.
Add `*.json` to the **non-resource export include filter**; the geometry and all
six atlas metadata files must remain readable as raw JSON. Export outside the staging
project. See [Godot's export guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html).

After editor import, run `godot --headless --path "$stage" --script res://tests/relic_art_runner.gd`
with `stage` set to the printed path. Then launch the exported build from a different
directory with no sibling `assets` folder: record the amber rubbing, check that the
relief appears and rotates, and exercise Room 1 through the debrief and replay. The
source launcher still defaults to reading the repository's sibling `assets` folder.
No standalone export was built or verified for this change.

### Stage a private Web Compatibility test (opt-in)

`python3 tools/stage_godot_export.py --web-preset` adds the **Silt Web Compatibility** preset to the new staging directory only. It targets an ordinary single-threaded Godot Web build and keeps the geometry and atlas JSON in the game pack. It does not overwrite the original offline browser game, publish a site, or build or install an Xbox app.

When matching Godot export templates are available and a run is authorized, point Godot at the printed staging path and use the preset to export into a separate, empty output folder. Keep `index.html`, the generated JavaScript, WebAssembly, pack, and any companion files together. Use a local supported origin, not `file://`, to check HTML boot, controller input, the rock-art viewer, and checkpoint persistence before trying an Xbox wrapper. See [Godot's Web export guide](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_web.html). This preset does not establish console support.
