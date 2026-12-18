extends SceneTree
## Authored end-to-end input runner for the native Sunstone route.

const MAIN_SCENE = preload("res://sunstone_greybox.tscn")
var failures: int = 0
var _export_button: Button
var _code: TextEdit


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = MAIN_SCENE.instantiate()
	root.add_child(game)
	var pad: Label = game.find_child("TombGamepadHint", true, false) as Label
	var objective: Label = game.find_child("TombObjective", true, false) as Label
	var status: Label = game.find_child("TombStatus", true, false) as Label
	var results: Label = game.find_child("TombResultsTitle", true, false) as Label
	var back: Button = game.find_child("TombCloseJournal", true, false) as Button
	_export_button = game.find_child("PortableSaveExport", true, false) as Button
	_code = game.find_child("PortableSaveCode", true, false) as TextEdit
	if not pad or not objective or not status or not results or not back or not _export_button or not _code:
		push_error("Controller tomb scene controls are missing")
		quit(1)
		return
	_expect(objective.text.contains("Amber rubbing"), "the objective points to the first rubbing")
	_axis(JOY_AXIS_LEFT_X, 0.35)
	_expect(_record().state.player.x == 0, "left stick drift is ignored")
	_axis(JOY_AXIS_LEFT_X, 0.9)
	_axis(JOY_AXIS_LEFT_X, 0.95)
	_expect(_record().state.player.x == 1, "a held stick moves one adjacent tile only")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_LEFT_X, -0.9)
	_expect(_record().state.player.x == 0, "returning to neutral permits another stick step")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_press(JOY_BUTTON_DPAD_RIGHT)
	var record: Dictionary = _record()
	_expect(record.state.player.x == 1, "D-pad chooses one adjacent tile")
	_press(JOY_BUTTON_START)
	_press(JOY_BUTTON_DPAD_LEFT)
	_axis(JOY_AXIS_LEFT_X, -0.85)
	_expect(_record().state.player.x == 1 and pad.text.contains("Journal"), "journal pauses pad movement")
	_press(JOY_BUTTON_B)
	_axis(JOY_AXIS_LEFT_X, -0.9)
	_expect(_record().state.player.x == 1, "held journal input does not move after closing the journal")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_press(JOY_BUTTON_A, 2)
	_expect(_record().state.rubbings.amber, "approach and inspect Amber by A")
	_expect(objective.text.contains("Jade rubbing"), "the objective updates after recording Amber")
	_press(JOY_BUTTON_B, 2)
	_expect(_record().state.room == "gallery", "approach and enter gallery by B")
	_press(JOY_BUTTON_RIGHT_SHOULDER, 4)
	_expect(_record().angle == 180, "right shoulder turns inspection view")
	_press(JOY_BUTTON_A, 2)
	_expect(_record().state.rubbings.jade, "Jade rubbing recorded")
	_expect(objective.text.contains("linked seal"), "two rubbings point to the seal without giving its answer")
	_press(JOY_BUTTON_X)
	_press(JOY_BUTTON_A, 2)
	_expect(pad.text.contains("Amber mark 1"), "seal editor opens at first mark")
	_press(JOY_BUTTON_B)
	_expect(not _record().state.opened, "abandoning seal entry does not open it")
	_press(JOY_BUTTON_A)
	for i: int in range(6):
		var count: int = [1, 2, 3, 3, 1, 2][i]
		_press(JOY_BUTTON_DPAD_UP, count)
		if i < 5:
			_press(JOY_BUTTON_DPAD_RIGHT)
	_press(JOY_BUTTON_A)
	_expect(_record().state.opened, "pad-only six-mark entry opens the seal")
	_expect(objective.text == "Enter the Sunstone Vault.", "opening the seal changes the objective to entering the vault")
	_press(JOY_BUTTON_Y)
	_press(JOY_BUTTON_B, 2)
	_expect(_record().state.room == "vault", "selected unlocked doorway leads to vault")
	_expect(objective.text == "Find and inspect the Sunstone.", "vault entry changes the objective to the artifact")
	_press(JOY_BUTTON_A, 2)
	_expect(_record().state.collected and status.text.contains("Expedition complete"),
		"pad-only route reaches the Sunstone ending")
	_expect(pad.text.contains("results and replay"), "completion shows how to read results or replay")
	_expect(objective.text.begins_with("Expedition complete"), "the objective reflects expedition completion")
	var completed: Dictionary = _record()
	_press(JOY_BUTTON_START)
	_expect(results.text == "Expedition complete" and results.is_visible_in_tree() and pad.text.contains("LB: replay"),
		"Menu opens the completed expedition results")
	_press(JOY_BUTTON_LEFT_SHOULDER)
	_expect(pad.text.contains("A: confirm") and _record() == completed, "replay is confirmation-gated")
	_press(JOY_BUTTON_B)
	_expect(results.is_visible_in_tree() and _record() == completed, "canceling replay keeps the completed expedition")
	back.pressed.emit()
	_expect(not results.is_visible_in_tree() and _record() == completed, "results Back button returns to optional exploration")
	_press(JOY_BUTTON_START)
	_press(JOY_BUTTON_LEFT_SHOULDER)
	_press(JOY_BUTTON_A)
	var replayed: Dictionary = _record()
	_expect(replayed.state.room == "court" and replayed.state.player.x == 0 and replayed.state.player.y == 4
		and not replayed.state.collected and not replayed.state.opened and not replayed.state.rubbings.amber
		and not replayed.state.rubbings.jade and replayed.angle == 0 and not results.is_visible_in_tree(),
		"confirmed replay starts a fresh expedition and closes the results")
	_expect(objective.text.contains("Amber rubbing"), "replay restores the initial objective")
	print("Controller tomb checks: %d failures" % failures)
	quit(1 if failures else 0)


func _press(button: JoyButton, count: int = 1) -> void:
	for index: int in range(count):
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = true
		root.push_input(event)
		var released: InputEventJoypadButton = InputEventJoypadButton.new()
		released.button_index = button
		released.pressed = false
		root.push_input(released)


func _axis(axis: JoyAxis, amount: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = amount
	root.push_input(event)


func _record() -> Dictionary:
	_export_button.pressed.emit()
	var value: Variant = JSON.parse_string(_code.text)
	return value if value is Dictionary else {"state": {"player": {"x": -99}, "room": "", "rubbings": {"amber": false, "jade": false}, "opened": false, "collected": false}, "angle": -1}


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
