extends RefCounted
## Browser v1 schema at the wire boundary; native Vector2i in live state.
## No file access and no caller mutation. A failed request carries no replacement state.

const Navigation = preload("res://dungeon_navigation.gd")
const ROOMS: Array[String] = ["court", "gallery", "vault"]
const SAVE_VERSION: int = 1
const SAVE_LIMIT: int = 20000
const LIMIT: int = 4
const INVALID_TILE: Vector2i = Vector2i(1000, 1000)

var navigation: Navigation


func _init(rules: Navigation) -> void:
	navigation = rules


func _failure(message: String) -> Dictionary:
	return {"ok": false, "error": message}


func _number(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v))


func _angle(v: Variant) -> bool:
	return _number(v) and v >= 0 and v < 360


func _integer_between(v: Variant, lower: int, upper: int) -> bool:
	return _number(v) and v >= lower and v <= upper and floor(float(v)) == float(v)


func _key(p: Vector2i) -> String:
	return "%d,%d" % [p.x, p.y]


func _tile(value: Variant) -> Vector2i:
	if value is Vector2i:
		if absi(value.x) <= LIMIT and absi(value.y) <= LIMIT:
			return value
	elif value is Dictionary:
		var x: Variant = value.get("x")
		var y: Variant = value.get("y")
		if _integer_between(x, -LIMIT, LIMIT) and _integer_between(y, -LIMIT, LIMIT):
			return Vector2i(int(x), int(y))
	return INVALID_TILE


func _tile_from_key(key: Variant) -> Vector2i:
	if not key is String or key.length() > 5:
		return INVALID_TILE
	var values: PackedStringArray = key.split(",", true)
	if values.size() != 2 or not values[0].is_valid_int() or not values[1].is_valid_int():
		return INVALID_TILE
	var tile: Vector2i = _tile(Vector2i(int(values[0]), int(values[1])))
	return tile if _key(tile) == key else INVALID_TILE


func _witnessed(state: Dictionary, room: String, prop: String) -> bool:
	var local: Dictionary = {"room": room}
	for key: String in state.visits[room]:
		local.player = _tile_from_key(key)
		if navigation.near(local, prop):
			return true
	return false


func _validated(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	var room: Variant = value.get("room")
	var facing: Variant = value.get("facing")
	if not room is String or not ROOMS.has(room) or not _angle(facing):
		return {}
	var player: Vector2i = _tile(value.get("player"))
	if player == INVALID_TILE:
		return {}
	var rubbings: Variant = value.get("rubbings")
	var secrets: Variant = value.get("secrets")
	var visits: Variant = value.get("visits")
	var opened: Variant = value.get("opened")
	var collected: Variant = value.get("collected")
	if not rubbings is Dictionary or not secrets is Dictionary or not visits is Dictionary:
		return {}
	for flag: Variant in [rubbings.get("amber"), rubbings.get("jade"), opened, collected,
			secrets.get("gallery"), secrets.get("vault")]:
		if not flag is bool:
			return {}
	if opened and not (rubbings.amber and rubbings.jade):
		return {}
	if not opened and (collected or room == "vault" or secrets.vault):
		return {}
	var raw_marks: Variant = secrets.get("dial", 0)
	if not _integer_between(raw_marks, 0, 3):
		return {}
	var marks: int = int(raw_marks)
	var clean_secrets: Dictionary = {"gallery": secrets.gallery, "vault": secrets.vault}
	if marks > 0:
		clean_secrets.dial = marks
	var clean_visits: Dictionary = {}
	for id: String in ROOMS:
		var history: Variant = visits.get(id)
		if not history is Array or history.size() > 81:
			return {}
		var local: Dictionary = {"room": id, "opened": opened}
		var unique: Dictionary = {}
		for key: Variant in history:
			var tile: Vector2i = _tile_from_key(key)
			if tile == INVALID_TILE or unique.has(key) or not navigation.clear(tile, tile, local):
				return {}
			unique[key] = true
		clean_visits[id] = history.duplicate()
	if not clean_visits.court.has("0,4") or not clean_visits[room].has(_key(player)):
		return {}
	if not navigation.clear(player, player, {"room": room, "opened": opened}):
		return {}
	var normal_entry: bool = clean_visits.court.has("0,-4") and clean_visits.gallery.has("0,4")
	var shortcut_entry: bool = marks == 3 and clean_visits.court.has("4,0") and clean_visits.gallery.has("-4,0")
	if not clean_visits.gallery.is_empty() and not (normal_entry or shortcut_entry):
		return {}
	if not clean_visits.vault.is_empty() and (not opened or not clean_visits.gallery.has("0,-4")
			or not clean_visits.vault.has("0,4")):
		return {}
	var clean: Dictionary = {
		"room": room, "player": player, "facing": float(facing),
		"rubbings": {"amber": rubbings.amber, "jade": rubbings.jade},
		"opened": opened, "collected": collected,
		"secrets": clean_secrets, "visits": clean_visits
	}
	for rule: Array in [
		[rubbings.amber, "court", "amber"], [rubbings.jade, "gallery", "jade"],
		[opened, "gallery", "seal"], [collected, "vault", "treasure"],
		[secrets.gallery, "gallery", "keepsake"], [secrets.vault, "vault", "keepsake"],
		[marks > 0, "court", "pillar"]
	]:
		if rule[0] and not _witnessed(clean, rule[1], rule[2]):
			return {}
	return clean


func encode(state: Dictionary, angle: float) -> Dictionary:
	if not is_finite(angle):
		return _failure("Invalid view angle.")
	var clean: Dictionary = _validated(state)
	if clean.is_empty():
		return _failure("Invalid or inconsistent dungeon save.")
	var player: Vector2i = clean.player
	clean.player = {"x": player.x, "y": player.y}
	var data: String = JSON.stringify({
		"version": SAVE_VERSION, "state": clean, "angle": navigation.normalize_view(angle)
	}, "", true, true)
	return {"ok": true, "data": data}


func decode(raw: Variant) -> Dictionary:
	if not raw is String or raw.length() > SAVE_LIMIT:
		return _failure("Missing or oversized save.")
	var parser: JSON = JSON.new()
	if parser.parse(raw) != OK:
		return _failure("Save is not valid JSON.")
	var value: Variant = parser.data
	if not value is Dictionary or not _integer_between(value.get("version"), SAVE_VERSION, SAVE_VERSION):
		return _failure("Unsupported save version.")
	var angle: Variant = value.get("angle")
	if not _angle(angle):
		return _failure("Invalid saved view angle.")
	var state: Dictionary = _validated(value.get("state"))
	if state.is_empty():
		return _failure("Invalid or inconsistent dungeon save.")
	return {"ok": true, "state": state, "angle": float(angle)}
