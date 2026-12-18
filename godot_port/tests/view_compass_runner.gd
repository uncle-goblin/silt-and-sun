extends SceneTree
## Authored scene test for view labels and preserved v1 custom angles.

const MAIN_SCENE = preload("res://sunstone_greybox.tscn")
const Compass = preload("res://view_compass.gd")
var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = MAIN_SCENE.instantiate()
	root.add_child(game)
	var label: Label = game.find_child("TombViewHeading", true, false) as Label
	var picker: OptionButton = game.find_child("TombViewPicker", true, false) as OptionButton
	var turn_left: Button = game.find_child("TombRotateLeft", true, false) as Button
	var turn_right: Button = game.find_child("TombRotateRight", true, false) as Button
	var edit: TextEdit = game.find_child("PortableSaveCode", true, false) as TextEdit
	var export_button: Button = game.find_child("PortableSaveExport", true, false) as Button
	var import_button: Button = game.find_child("PortableSaveImport", true, false) as Button
	if not label or not picker or not turn_left or not turn_right or not edit or not export_button or not import_button:
		push_error("View compass controls are not wired")
		quit(1)
		return

	_expect(label.text.contains("North") and picker.selected == 0, "North on fresh state")
	turn_left.pressed.emit()
	_expect(label.text.contains("Northwest") and picker.selected == 7, "Westward turn wraps view")
	turn_right.pressed.emit()
	_expect(picker.selected == 0, "Eastward turn crosses seam")
	picker.select(2)
	picker.item_selected.emit(2)
	_expect(label.text.contains("East") and label.text.contains("90.0"), "direct cardinal view")
	export_button.pressed.emit()
	var record: Variant = JSON.parse_string(edit.text)
	if not record is Dictionary:
		push_error("No portable record to exercise custom view")
		quit(1)
		return
	_expect(record.angle == 90 and record.state.facing == 180, "view does not change movement facing")
	record.angle = 17.5
	edit.text = JSON.stringify(record)
	import_button.pressed.emit()
	_expect(picker.selected == Compass.HEADINGS.size() and label.text.contains("17.5"), "custom imported angle stays exact")
	export_button.pressed.emit()
	record = JSON.parse_string(edit.text)
	_expect(record is Dictionary and record.angle == 17.5, "sync never rounds the saved angle")
	_expect(Compass.heading(359.0) == "North" and Compass.heading(225.0) == "Southwest", "heading seam")
	print("View compass checks: %d failures" % failures)
	quit(1 if failures else 0)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
