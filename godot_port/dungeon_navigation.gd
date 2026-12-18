extends RefCounted
## Pure movement, room entry and existing-state inspection guards.
## Wire renderer and UI separately; never save a visual position.

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)
]

var _geometry: Dictionary


func _init(geometry: Dictionary) -> void:
	_geometry = geometry.duplicate(true)


func reset() -> Dictionary:
	return {
		"room": "court", "player": Vector2i(0, 4), "facing": 180.0,
		"rubbings": {"amber": false, "jade": false},
		"opened": false, "collected": false,
		"secrets": {"gallery": false, "vault": false},
		"visits": {"court": ["0,4"], "gallery": [], "vault": []}
	}


func _room(state: Dictionary) -> Dictionary:
	return _geometry.rooms[state.room]


func _position(row: Array, offset: int = 1) -> Vector2i:
	return Vector2i(int(row[offset]), int(row[offset + 1]))


func _key(tile: Vector2i) -> String:
	return "%d,%d" % [tile.x, tile.y]


func _in_grid(tile: Vector2i) -> bool:
	var limit: int = int(_geometry.limit)
	return absi(tile.x) <= limit and absi(tile.y) <= limit


func _world(tile: Vector2i) -> Vector2:
	return Vector2(tile) * float(_geometry.step)


func clear(a: Vector2i, b: Vector2i, state: Dictionary) -> bool:
	var start: Vector2 = _world(a)
	var segment: Vector2 = _world(b) - start
	var length_sq: float = segment.length_squared()
	for row: Array in _room(state).props:
		var radius: float = float(row[3])
		if radius <= 0.0 or (row[0] == "seal" and state.opened):
			continue
		var center: Vector2 = _world(_position(row))
		var t: float = 0.0
		if length_sq > 0.0:
			t = clampf((center - start).dot(segment) / length_sq, 0.0, 1.0)
		if (start + segment * t).distance_to(center) < radius + float(_geometry.padding):
			return false
	return true


func legal(a: Vector2i, b: Vector2i, state: Dictionary) -> bool:
	var delta: Vector2i = b - a
	return _in_grid(a) and _in_grid(b) and absi(delta.x) + absi(delta.y) == 1 and clear(a, b, state)


func _record_visit(state: Dictionary, tile: Vector2i) -> void:
	var visits: Array = state.visits[state.room]
	var key: String = _key(tile)
	if not visits.has(key):
		visits.append(key)


func normalize_view(degrees: float) -> float:
	return fposmod(degrees, 360.0)


func step(state: Dictionary, target: Vector2i) -> Dictionary:
	var before: Vector2i = state.player
	if not legal(before, target, state):
		return state
	var next: Dictionary = state.duplicate(true)
	var delta: Vector2i = target - before
	next.player = target
	next.facing = normalize_view(rad_to_deg(atan2(-float(delta.x), float(delta.y))))
	_record_visit(next, target)
	return next


func step_relative(state: Dictionary, direction: int, view: float) -> Dictionary:
	if direction < 0 or direction >= DIRECTIONS.size() or not is_finite(view):
		return state
	var shift: int = floori(normalize_view(view) / 90.0 + 0.5)
	var player: Vector2i = state.player
	return step(state, player + DIRECTIONS[posmod(direction - shift, 4)])


func route(state: Dictionary, target: Vector2i) -> Variant:
	if not _in_grid(target):
		return null
	var start: Vector2i = state.player
	var queue: Array[Vector2i] = [start]
	var previous: Dictionary = {}
	previous[start] = null
	var index: int = 0
	while index < queue.size():
		var tile: Vector2i = queue[index]
		index += 1
		if tile == target:
			var path: Array[Vector2i] = []
			while tile != start:
				path.append(tile)
				tile = previous[tile]
			path.reverse()
			return path
		for offset: Vector2i in DIRECTIONS:
			var candidate: Vector2i = tile + offset
			if not previous.has(candidate) and legal(tile, candidate, state):
				previous[candidate] = tile
				queue.append(candidate)
	return null


func doors(state: Dictionary) -> Array:
	var room: Dictionary = _room(state)
	var result: Array = room.doors.duplicate(true)
	if int(state.secrets.get("dial", 0)) == 3:
		result.append_array(room.shortcuts.duplicate(true))
	return result


func enter(state: Dictionary, door: String) -> Dictionary:
	for row: Array in doors(state):
		if row[0] != door:
			continue
		if row[6] and not state.opened:
			return {"state": state, "result": "locked-door"}
		if state.player != _position(row):
			return {"state": state, "result": "door-distance"}
		var next: Dictionary = state.duplicate(true)
		var arrival: Vector2i = _position(row, 4)
		next.room = row[3]
		next.player = arrival
		if not clear(arrival, arrival, next):
			return {"state": state, "result": "blocked-arrival"}
		_record_visit(next, arrival)
		return {"state": next, "result": "entered"}
	return {"state": state, "result": "unknown-door"}


func near(state: Dictionary, prop: String) -> bool:
	var player: Vector2i = state.player
	for row: Array in _room(state).props:
		if row[0] == prop:
			return _world(player).distance_to(_world(_position(row))) <= float(_geometry.reach)
	return false


func inspection_guard(state: Dictionary, prop: String, view: float) -> String:
	if not is_finite(view):
		return "unavailable"
	for row: Array in _room(state).props:
		if row[0] != prop:
			continue
		if (prop == "seal" and state.opened) or (prop == "treasure" and state.collected):
			return "unavailable"
		if prop == "keepsake":
			var allowed: float = 180.0 if state.room == "vault" else 270.0
			if state.secrets.get(state.room, false) or absf(fposmod(view - allowed + 180.0, 360.0) - 180.0) > 35.0:
				return "unavailable"
		if not near(state, prop):
			return "too-far"
		return "ready"
	return "unavailable"
