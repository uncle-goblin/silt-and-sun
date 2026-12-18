extends RefCounted
## Source-only puzzle rules for the browser parity contract.
## The renderer supplies occlusion for the resolved prop, not progress state.

const Navigation = preload("res://dungeon_navigation.gd")
const ANGLES: Dictionary = {"amber": [0.0, 0.0, 42.0], "jade": [180.0, 0.0, 42.0]}
const ANSWERS: Dictionary = {
	"amber": ["diamond", "peak", "ring"], "jade": ["ring", "diamond", "peak"]
}
const SCARAB: Array[float] = [0.0, 90.0, 270.0]

var navigation: Navigation


func _init(rules: Navigation) -> void:
	navigation = rules


func _distance(a: float, b: float) -> float:
	return absf(fposmod(a - b + 180.0, 360.0) - 180.0)


func _result(state: Dictionary, code: String) -> Dictionary:
	return {"state": state, "result": code}


func inspect(state: Dictionary, prop: String, view: float, occluded: bool = false) -> Dictionary:
	var guard: String = navigation.inspection_guard(state, prop, view)
	if guard != "ready":
		return _result(state, guard)
	if prop == "pillar" and state.room == "court":
		var stage: int = int(state.secrets.get("dial", 0))
		if stage < 0 or stage >= SCARAB.size() or _distance(view, SCARAB[stage]) > 9.0:
			return _result(state, "dial")
		var next: Dictionary = state.duplicate(true)
		next.secrets.dial = stage + 1
		return _result(next, "dial")
	if ANGLES.has(prop):
		var config: Array = ANGLES[prop]
		if _distance(view + float(config[0]), float(config[1])) > float(config[2]):
			return _result(state, "wrong-side")
		if occluded:
			return _result(state, "occluded")
		# Match the browser outcome even for a repeated rubbing.
		var next: Dictionary = state.duplicate(true)
		next.rubbings[prop] = true
		return _result(next, "readable")
	if prop == "treasure" or prop == "keepsake":
		if occluded:
			return _result(state, "occluded")
		var next: Dictionary = state.duplicate(true)
		if prop == "treasure":
			next.collected = true
			return _result(next, "collected")
		next.secrets[state.room] = true
		return _result(next, "keepsake")
	return _result(state, "seal" if prop == "seal" else "pillar")


func submit(state: Dictionary, options: Dictionary) -> Dictionary:
	if state.room != "gallery" or state.opened:
		return state
	if navigation.inspection_guard(state, "seal", 0.0) != "ready":
		return state
	for id: String in ["amber", "jade"]:
		if not state.rubbings[id] or options.get(id) != ANSWERS[id]:
			return state
	var next: Dictionary = state.duplicate(true)
	next.opened = true
	return next


func progress(state: Dictionary) -> Dictionary:
	var dial: int = int(state.secrets.get("dial", 0))
	var recovered: int = int(state.collected) + int(dial == 3) + int(state.secrets.gallery) + int(state.secrets.vault)
	var rooms_visited: int = 0
	for visits: Array in state.visits.values():
		if not visits.is_empty():
			rooms_visited += 1
	return {
		"room": state.room, "position": [state.player.x, state.player.y],
		"opened": state.opened, "amber": state.rubbings.amber,
		"jade": state.rubbings.jade, "dial": dial, "roomsVisited": rooms_visited,
		"treasuresRecovered": recovered, "mainComplete": state.collected,
		"collectionComplete": recovered == 4
	}
