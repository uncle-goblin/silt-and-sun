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

Future runtime check of all 37 commands in the canonical fixture, including the three v1 save round trips:
```sh
godot --headless --path godot_port --script res://tests/puzzle_trace_runner.gd
```

The file-free v1 codec accepts browser imports and emits the same JSON fields. It validates by reconstruction before offering a new state; malformed data returns an error with no replacement state. The fixture runner checks the four browser-generated golden saves and invalid samples. Initial UI must keep its active state on a failed decode. Godot's built-in JSON parser handles syntax; the strict checks here concern the v1 payload and progression. Renderer occlusion and the playable greybox remain. Neither native runner has been executed.
