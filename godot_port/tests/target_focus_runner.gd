extends SceneTree
## Authored scene check for the board-to-target interaction, not the browser.

const MAIN_SCENE = preload("res://sunstone_greybox.tscn")
var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = MAIN_SCENE.instantiate()
	root.add_child(game)
	# Amber prop is at (-2,0); the court pillar is at (0,2).
	var amber: Button = game.find_child("Tile_2_4", true, false) as Button
	var pillar: Button = game.find_child("Tile_4_6", true, false) as Button
	var target: Label = game.find_child("TombTargetHint", true, false) as Label
	var picker: OptionButton = game.find_child("TombObjectPicker", true, false) as OptionButton
	var inspect: Button = game.find_child("TombInspect", true, false) as Button
	var export_button: Button = game.find_child("PortableSaveExport", true, false) as Button
	var edit: TextEdit = game.find_child("PortableSaveCode", true, false) as TextEdit
	if not amber or not pillar or not target or not picker or not inspect or not export_button or not edit:
		push_error("Greybox target controls are not wired")
		quit(1)
		return

	_expect(not amber.disabled, "solid Amber prop is clickable as a target")
	amber.pressed.emit()
	_expect(picker.get_item_text(picker.selected) == "Amber reliquary", "map and picker select the same object")
	_expect(amber.text.ends_with("*") and target.text.contains("in reach"), "visible target selection and reach")
	export_button.pressed.emit()
	var saved: Dictionary = JSON.parse_string(edit.text)
	_expect(saved.state.player != {"x": -2, "y": 0}, "approach does not walk inside the prop")
	_expect(not saved.state.rubbings.amber, "approaching the prop does not record the rubbing")
	inspect.pressed.emit()
	export_button.pressed.emit()
	saved = JSON.parse_string(edit.text)
	_expect(saved.state.rubbings.amber, "explicit inspection records the rubbing")

	pillar.pressed.emit()
	_expect(pillar.text.ends_with("*") and not amber.text.ends_with("*"), "only the new object is marked")
	_expect(target.text.contains("Stone pillar"), "new selection is reflected in the action hint")
	print("Greybox target controls: %d failures" % failures)
	quit(1 if failures else 0)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
