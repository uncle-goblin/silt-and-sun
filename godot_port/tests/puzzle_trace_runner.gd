extends SceneTree

const Navigation = preload("res://dungeon_navigation.gd")
const Puzzles = preload("res://dungeon_puzzles.gd")
const Save = preload("res://dungeon_save.gd")

var failures: int = 0
var checked_commands: int = 0
var save_roundtrips: int = 0


func _initialize() -> void:
	var geometry: Variant = _json("res://dungeon_geometry.json")
	# Both runtimes consume the one canonical fixture in the browser repository.
	var parent: String = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var fixture: Variant = _json(parent.path_join("fixtures/godot-port-v1.json"))
	var golden: Variant = _json(parent.path_join("fixtures/godot-saves-v1.json"))
	if not geometry is Dictionary or not fixture is Dictionary or not golden is Dictionary:
		push_error("Port geometry or canonical puzzle trace is missing")
		quit(1)
		return
	if int(geometry.get("schema", 0)) != 1 or int(fixture.get("fixtureVersion", 0)) != 1:
		push_error("Unsupported port geometry or canonical puzzle trace")
		quit(1)
		return
	var nav = Navigation.new(geometry)
	var puzzles = Puzzles.new(nav)
	var codec = Save.new(nav)
	for scenario: Dictionary in fixture.scenarios:
		_run(nav, puzzles, codec, scenario)
	_expect(checked_commands == 37, "37 fixture commands exercised")
	_expect(save_roundtrips == 3, "3 v1 fixture save round trips completed")
	_check_golden(codec, golden)
	_check_occlusion(nav, puzzles)
	print("%d fixture commands checked, %d save round trips, %d failures" % [
		checked_commands, save_roundtrips, failures
	])
	quit(1 if failures else 0)


func _json(file: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(file))


func _point(at: Array) -> Vector2i:
	return Vector2i(int(at[0]), int(at[1]))


func _run(nav, puzzles, codec, scenario: Dictionary) -> void:
	var state: Dictionary = nav.reset()
	for index: int in range(scenario.steps.size()):
		var command: Dictionary = scenario.steps[index]
		var label: String = "%s step %d (%s)" % [scenario.id, index + 1, command.op]
		var before: Dictionary = state
		var baseline: Dictionary = state.duplicate(true)
		match command.op:
			"route":
				_expect((nav.route(state, _point(command.at)) != null) == command.reachable, label)
			"walk":
				var target: Vector2i = _point(command.at)
				var path: Variant = nav.route(state, target)
				_expect(path != null, label + " reachable")
				if path != null:
					for tile: Vector2i in path:
						state = nav.step(state, tile)
				_expect(state.player == target, label + " walk endpoint")
			"step":
				state = nav.step(state, _point(command.at))
			"enter":
				var reply: Dictionary = nav.enter(state, command.door)
				_expect(reply.result == command.result, label + " result")
				state = reply.state
			"inspect":
				var reply: Dictionary = puzzles.inspect(state, command.prop, float(command.angle))
				_expect(reply.result == command.result, label + " result")
				state = reply.state
			"submit":
				state = puzzles.submit(state, {"amber": command.amber, "jade": command.jade})
			"roundtrip":
				var encoded: Dictionary = codec.encode(state, float(command.angle))
				_expect(encoded.ok, label + " encoded")
				if encoded.ok:
					var decoded: Dictionary = codec.decode(encoded.data)
					_expect(decoded.ok, label + " decoded")
					if decoded.ok:
						_expect(decoded.angle == float(command.expectedAngle), label + " normalized angle")
						_expect(decoded.state == state, label + " state preserved")
						state = decoded.state
						save_roundtrips += 1
			_:
				_expect(false, label + " unknown command")
				continue
		checked_commands += 1
		_expect(before == baseline, label + " did not mutate prior state")
		if command.has("changed"):
			_expect((state != baseline) == command.changed, label + " state change")
		var observed: Dictionary = puzzles.progress(state)
		var expected: Dictionary = command.get("expect", {})
		for key: String in expected:
			var actual: Variant = observed.get(key)
			if key == "position":
				_expect(_point(actual) == _point(expected[key]), label + " " + key)
			elif actual is int:
				_expect(actual == int(expected[key]), label + " " + key)
			else:
				_expect(actual == expected[key], label + " " + key)


func _check_golden(codec, golden: Dictionary) -> void:
	_expect(int(golden.get("version", 0)) == 1 and golden.captures.size() == 4, "four browser v1 golden saves")
	for capture: Dictionary in golden.captures:
		var actual: Dictionary = codec.decode(JSON.stringify(capture.payload))
		_expect(actual.ok, capture.id + " browser save imports")
		if actual.ok:
			var reopened: Dictionary = codec.encode(actual.state, actual.angle)
			_expect(reopened.ok, capture.id + " native export")
			if reopened.ok:
				_expect(JSON.parse_string(reopened.data) == capture.payload, capture.id + " same v1 payload")
	var base: Dictionary = golden.captures[0].payload
	var wrong_version: Dictionary = base.duplicate(true)
	wrong_version.version = 2
	var fake_finish: Dictionary = base.duplicate(true)
	fake_finish.state.collected = true
	var bad_tile: Dictionary = base.duplicate(true)
	bad_tile.state.visits.court.append("-0,4")
	var duplicate: Dictionary = base.duplicate(true)
	duplicate.state.visits.court.append("0,4")
	var phantom_shortcut: Dictionary = base.duplicate(true)
	phantom_shortcut.state.visits.gallery.append("-4,0")
	var invalid_marks: Dictionary = base.duplicate(true)
	invalid_marks.state.secrets.dial = 4
	for bad: Dictionary in [wrong_version, fake_finish, bad_tile, duplicate, phantom_shortcut, invalid_marks]:
		var rejected: Dictionary = codec.decode(JSON.stringify(bad))
		_expect(not rejected.ok and not rejected.has("state"), "invalid save cannot replace live state")
	_expect(not codec.decode("{broken").ok, "malformed JSON rejected")
	_expect(not codec.decode("x".repeat(20001)).ok, "oversized save rejected")


func _check_occlusion(nav, puzzles) -> void:
	var state: Dictionary = nav.reset()
	var path: Variant = nav.route(state, Vector2i(-4, 0))
	_expect(path != null, "occlusion sample target is reachable")
	if path == null:
		return
	for tile: Vector2i in path:
		state = nav.step(state, tile)
	var blocked: Dictionary = puzzles.inspect(state, "amber", 0.0, true)
	_expect(blocked.result == "occluded" and blocked.state == state, "occlusion blocks rubbing without a state change")
	_expect(puzzles.inspect(state, "amber", 180.0, true).result == "wrong-side", "orientation failure takes priority")


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
