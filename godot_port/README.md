# Silt & Sun · Godot navigation foundation

This is a scene-independent Godot 4 source candidate, not the playable build. Open the root browser `index.html` to play. No native renderer or scene is provided.

- `dungeon_navigation.gd` owns integer movement, stable north/east/south/west routing, camera-relative input, collision, unique visits, doorway traversal, and visibility/proximity guards.
- `dungeon_geometry.json` contains the same three rooms and shortcut geometry as the browser reference. Each prop is `[id,x,y,radius]`; each door is `[id,x,y,destination,arrivalX,arrivalY,locked]`. Tile coordinates are integers and radii are in world units. Future UI may consume the data; the rules do not read disk or mutate caller state.
- View angle is an explicit input, not part of movement state. An inspection guard result of `ready` only means the prop passed visibility and proximity; it does not read a rubbing or award anything.

Reference test, from repository root: `node --test tests/godot-navigation-reference.test.cjs`

Future local Godot runtime check (not run in this checkpoint):
```sh
godot --headless --path godot_port --script res://tests/navigation_runner.gd
```

The puzzle rules now implement view-dependent rubbings, the optional scarab, linked seal, Sunstone and keepsake award commands, and a fixture-facing progress snapshot. Occlusion is a caller-supplied boolean; actual renderer integration remains outstanding.

Future runtime check of the 34 supported commands in the canonical fixture (three save round trips are explicitly deferred):
```sh
godot --headless --path godot_port --script res://tests/puzzle_trace_runner.gd
```

Still to port: v1 save validation and encoding/decoding, renderer occlusion query, and the playable greybox. Neither native runner has been executed.
