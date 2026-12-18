extends SceneTree
## Authored headless scene test; uses the real buttons and v1 codec.

const MAIN_SCENE = preload("res://sunstone_greybox.tscn")
var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = MAIN_SCENE.instantiate()
	root.add_child(game)
	var toggle: Button = game.find_child("PortableSaveToggle", true, false) as Button
	var export_button: Button = game.find_child("PortableSaveExport", true, false) as Button
	var import_button: Button = game.find_child("PortableSaveImport", true, false) as Button
	var edit: TextEdit = game.find_child("PortableSaveCode", true, false) as TextEdit
	var notice: Label = game.find_child("PortableSaveNotice", true, false) as Label
	if not toggle or not export_button or not import_button or not edit or not notice:
		push_error("Portable save UI is not wired")
		quit(1)
		return

	toggle.pressed.emit()
	_expect(edit.is_visible_in_tree(), "opened save panel by button")
	export_button.pressed.emit()
	var fresh: Variant = JSON.parse_string(edit.text)
	_expect(fresh is Dictionary, "fresh export is JSON")
	if fresh is Dictionary:
		_expect(fresh.version == 1 and fresh.state.room == "court" and fresh.angle == 0,
			"fresh export preserves browser schema and camera")

	var repo: String = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var golden: Variant = JSON.parse_string(FileAccess.get_file_as_string(repo.path_join("fixtures/godot-saves-v1.json")))
	if not golden is Dictionary or golden.captures.size() < 2:
		push_error("Browser golden imports fixture is missing")
		quit(1)
		return
	var completed: Dictionary = golden.captures[1].payload
	edit.text = JSON.stringify(completed)
	import_button.pressed.emit()
	_expect(notice.text.begins_with("Imported"), "valid import reports success")
	export_button.pressed.emit()
	_expect(JSON.parse_string(edit.text) == completed, "browser-completed save re-exports without loss")

	var bad: Dictionary = completed.duplicate(true)
	bad.state.visits.vault.clear()
	edit.text = JSON.stringify(bad)
	var pending_text: String = edit.text
	import_button.pressed.emit()
	_expect(notice.text.contains("Current expedition was kept"), "bad import reports preserved state")
	_expect(edit.text == pending_text, "failed import preserves pasted text")
	export_button.pressed.emit()
	_expect(JSON.parse_string(edit.text) == completed, "failed import preserves live state and angle")

	var alternate: Dictionary = golden.captures[3].payload
	edit.text = JSON.stringify(alternate)
	import_button.pressed.emit()
	export_button.pressed.emit()
	_expect(JSON.parse_string(edit.text) == alternate, "later valid import fully replaces prior progression")
	print("Portable save scene checks: %d failures" % failures)
	quit(1 if failures else 0)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
