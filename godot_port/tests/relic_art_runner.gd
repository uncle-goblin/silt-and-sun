extends SceneTree
## Authored scene smoke test for either the source or staged packaged art.

const MAIN_SCENE = preload("res://sunstone_greybox.tscn")
const ArtPreview = preload("res://relic_art_preview.gd")
var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = MAIN_SCENE.instantiate()
	root.add_child(game)
	var art: ArtPreview = game.find_child("TombArtPreview", true, false) as ArtPreview
	var amber: Button = game.find_child("Tile_2_4", true, false) as Button
	var inspect: Button = game.find_child("TombInspect", true, false) as Button
	var turn: Button = game.find_child("TombRotateRight", true, false) as Button
	if not art or not amber or not inspect or not turn:
		push_error("Relic preview controls are not wired")
		quit(1)
		return

	_expect(art.preview_state().status == "hidden", "unrecorded rubbing cannot expose its engraving")
	amber.pressed.emit()
	_expect(art.preview_state().status == "hidden", "approach alone keeps the clue hidden")
	inspect.pressed.emit()
	var opened: Dictionary = art.preview_state()
	_expect(opened.asset == "relic" and opened.status == "ready" and opened.layers == 72, "real relic atlas loaded after reading")
	turn.pressed.emit()
	_expect(art.preview_state().angle == 45.0, "preview follows inspection view")
	if ProjectSettings.get_setting(ArtPreview.PACKAGED_SETTING, false) == true:
		for prop: String in ArtPreview.ATLAS:
			art.show_prop(prop, "court", 0.0, true)
			var entry: Dictionary = art.preview_state()
			_expect(entry.status == "ready" and entry.layers > 0, "packaged atlas loads for " + prop)
	art.set_asset_root("res://missing-art-fixture")
	art.show_prop("amber", "court", 0.0, true)
	_expect(art.preview_state().status == "missing", "missing art does not crash the scene")
	print("Relic art preview checks: %d failures" % failures)
	quit(1 if failures else 0)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
