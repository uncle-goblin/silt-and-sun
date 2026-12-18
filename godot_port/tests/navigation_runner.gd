extends SceneTree

const Navigation = preload("res://dungeon_navigation.gd")
var failures: int = 0
var checks: int = 0


func _initialize() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://dungeon_geometry.json"))
	if not data is Dictionary or int(data.get("schema", 0)) != 1:
		push_error("Navigation geometry could not be loaded")
		quit(1)
		return
	var nav = Navigation.new(data)
	var state: Dictionary = nav.reset()
	var start: Dictionary = state.duplicate(true)
	_check(nav.route(state, Vector2i(5, 0)) == null, "out-of-bounds route")
	_check(nav.route(state, Vector2i(0, 2)) == null, "pillar tile is blocked")
	_check(nav.step(state, Vector2i(0, 2)) == state, "skip rejected")
	_check(nav.route(state, state.player) == [], "zero-length route is valid")
	_check(nav.route(state, Vector2i(1, 3)) == [Vector2i(0, 3), Vector2i(1, 3)], "north-first tie break")
	_check(nav.step_relative(state, 0, 90.0).player == Vector2i(-1, 4), "camera-relative movement")
	_check(nav.normalize_view(-1.0) == 359.0, "camera seam")
	_check(nav.enter(state, "to-gallery").result == "door-distance", "distance guard")
	_check(nav.enter(state, "secret-gallery").result == "unknown-door", "shortcut hidden")
	_check(nav.inspection_guard(state, "amber", 0.0) == "too-far", "remote inspection")
	var near: Dictionary = _walk(nav, state, Vector2i(-4, 0))
	_check(nav.inspection_guard(near, "amber", 0.0) == "ready", "in-range guard, not puzzle acceptance")
	_check(state == start, "state and visit list are immutable")
	var room_exit: Dictionary = _walk(nav, state, Vector2i(0, -4))
	var found: Dictionary = nav.enter(room_exit, "to-gallery")
	_check(found.result == "entered", "normal entry")
	_check(found.state.player == Vector2i(0, 4), "arrival tile")
	_check(found.state.visits.gallery == ["0,4"], "arrival recorded")
	_check(nav.enter(found.state, "to-vault").result == "locked-door", "vault remains locked")
	var keepsake: Dictionary = _walk(nav, found.state, Vector2i(-3, 4))
	_check(nav.inspection_guard(keepsake, "keepsake", 0.0) == "unavailable", "keepsake wrong view")
	_check(nav.inspection_guard(keepsake, "keepsake", -90.0) == "ready", "keepsake yaw seam")
	state.secrets.dial = 3 # Synthetic state: scarab award is outside this port slice.
	var shortcut = nav.enter(_walk(nav, state, Vector2i(4, 0)), "secret-gallery")
	_check(shortcut.result == "entered" and shortcut.state.player == Vector2i(-4, 0), "unlocked shortcut")
	var back = nav.enter(shortcut.state, "secret-court")
	_check(back.result == "entered" and back.state.player == Vector2i(4, 0), "reciprocal shortcut")
	print("%d navigation checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _walk(nav, state: Dictionary, target: Vector2i) -> Dictionary:
	var path: Variant = nav.route(state, target)
	if path == null:
		_check(false, "fixture target has a route: %s" % target)
		return state
	for tile: Vector2i in path:
		state = nav.step(state, tile)
	return state


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)
