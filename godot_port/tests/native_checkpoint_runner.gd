extends SceneTree
## Authored checkpoint test; writes to a unique cache fixture, never user://.

const MAIN = preload("res://sunstone_greybox.tscn")
const Slot = preload("res://native_checkpoint.gd")
const Save = preload("res://dungeon_save.gd")
const Nav = preload("res://dungeon_navigation.gd")
var failures: int = 0
var _directory: String
var _export: Button
var _code: TextEdit


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_directory = OS.get_cache_dir().path_join("silt-slot-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	if DirAccess.dir_exists_absolute(_directory) or DirAccess.make_dir_absolute(_directory) != OK:
		push_error("Could not create isolated checkpoint fixture")
		quit(1)
		return
	var game = MAIN.instantiate()
	game.checkpoint_root_override = _directory
	root.add_child(game)
	_export = game.find_child("PortableSaveExport", true, false) as Button
	_code = game.find_child("PortableSaveCode", true, false) as TextEdit
	var notice: Label = game.find_child("TombCheckpointStatus", true, false) as Label
	if not _export or not _code or not notice:
		_expect(false, "checkpoint scene controls")
	else:
		_check_ui(notice)
	_check_storage()
	for file: String in DirAccess.get_files_at(_directory):
		_expect(DirAccess.remove_absolute(_directory.path_join(file)) == OK, "remove fixture file")
	for dir: String in DirAccess.get_directories_at(_directory):
		_expect(DirAccess.remove_absolute(_directory.path_join(dir)) == OK, "remove blocking fixture directory")
	_expect(DirAccess.remove_absolute(_directory) == OK, "remove fixture directory")
	print("Offline checkpoint checks: %d failures" % failures)
	quit(1 if failures else 0)


func _check_ui(notice: Label) -> void:
	var primary: String = _directory.path_join(Slot.PRIMARY)
	_expect(not FileAccess.file_exists(primary), "scene start writes no checkpoint")
	_press(JOY_BUTTON_START)
	_press(JOY_BUTTON_X)
	_expect(not FileAccess.file_exists(primary), "request alone does not write")
	_press(JOY_BUTTON_A)
	_expect(FileAccess.file_exists(primary) and notice.text.contains("saved"), "controller confirms offline save")
	_press(JOY_BUTTON_B)
	_press(JOY_BUTTON_DPAD_RIGHT)
	_expect(_record_x() == 1, "movement after saving")
	_press(JOY_BUTTON_START)
	_press(JOY_BUTTON_Y)
	_press(JOY_BUTTON_B)
	_expect(_record_x() == 1 and notice.text.contains("canceled"), "cancel resume preserves progression")
	_press(JOY_BUTTON_Y)
	_code.text = "keep this unsaved portable text"
	_press(JOY_BUTTON_A)
	_expect(_code.text == "keep this unsaved portable text", "resume does not overwrite portable paste")
	_expect(_record_x() == 0 and notice.text.contains("restored"), "controller confirms resumed position")


func _check_storage() -> void:
	var geometry: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://dungeon_geometry.json"))
	if not geometry is Dictionary:
		_expect(false, "geometry available")
		return
	var nav = Nav.new(geometry)
	var codec = Save.new(nav)
	var slot = Slot.new(codec, _directory)
	var first: Dictionary = nav.reset()
	var second: Dictionary = nav.step(first, Vector2i(1, 4))
	var primary: String = _directory.path_join(Slot.PRIMARY)
	var backup: String = _directory.path_join(Slot.BACKUP)
	var pending: String = _directory.path_join(Slot.PENDING)
	if not slot.read_checkpoint().ok:
		_expect(slot.write_checkpoint(first, 0.0).ok, "create fixture initial checkpoint")
	_expect(slot.write_checkpoint(second, 90.0).ok, "save rotates prior valid state")
	var current: Dictionary = slot.read_checkpoint()
	_expect(current.ok and not current.recovered and current.state == second and current.angle == 90.0,
		"valid primary roundtrip")
	var before: String = FileAccess.get_file_as_string(primary)
	var invalid: Dictionary = second.duplicate(true)
	invalid.collected = true
	_expect(not slot.write_checkpoint(invalid, 0.0).ok and FileAccess.get_file_as_string(primary) == before,
		"invalid new state cannot replace current save")
	_expect(DirAccess.make_dir_absolute(pending) == OK, "block staged destination")
	_expect(not slot.write_checkpoint(first, 0.0).ok and FileAccess.get_file_as_string(primary) == before,
		"staging failure preserves primary")
	_expect(DirAccess.remove_absolute(pending) == OK, "unblock staged destination")
	var file: FileAccess = FileAccess.open(primary, FileAccess.WRITE)
	if not file:
		_expect(false, "open fixture primary to corrupt")
		return
	file.store_string("{fixture corruption")
	file.close()
	var rescued: Dictionary = slot.read_checkpoint()
	_expect(rescued.ok and rescued.recovered and rescued.state == first and rescued.angle == 0.0,
		"corrupt primary resumes validated backup")
	var saved_backup: String = FileAccess.get_file_as_string(backup)
	_expect(not slot.write_checkpoint(second, 0.0).ok \
		and FileAccess.get_file_as_string(primary) == "{fixture corruption" \
		and FileAccess.get_file_as_string(backup) == saved_backup, "suspect files are not silently overwritten")


func _record_x() -> int:
	_export.pressed.emit()
	var record: Variant = JSON.parse_string(_code.text)
	return int(record.state.player.x) if record is Dictionary else -99


func _press(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		root.push_input(event)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
