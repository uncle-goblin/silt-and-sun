extends RefCounted
## Single manual checkpoint. Staging and backup are always on the same volume.
## Both codec validation and a second read of the staged bytes precede replacement.

const Save = preload("res://dungeon_save.gd")
const PRIMARY: String = "silt-sun-checkpoint-v1.json"
const BACKUP: String = "silt-sun-checkpoint-v1.bak"
const PENDING: String = "silt-sun-checkpoint-v1.new"

var _codec: Save
var _root: String


func _init(codec: Save, directory: String = "") -> void:
	_codec = codec
	_root = ProjectSettings.globalize_path("user://" if directory.is_empty() else directory)


func _failure(message: String) -> Dictionary:
	return {"ok": false, "error": message}


func _read(name: String) -> Dictionary:
	var path: String = _root.path_join(name)
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if not file:
		return _failure("Checkpoint could not be read.")
	if file.get_length() > Save.SAVE_LIMIT:
		file.close()
		return _failure("Checkpoint exceeds the v1 size limit.")
	var raw: String = file.get_as_text()
	file.close()
	return _codec.decode(raw)


func read_checkpoint() -> Dictionary:
	var current: Dictionary = _read(PRIMARY)
	if current.ok:
		current.recovered = false
		return current
	var fallback: Dictionary = _read(BACKUP)
	if fallback.ok:
		fallback.recovered = true
		return fallback
	return _failure("No readable offline checkpoint or backup.")


func write_checkpoint(state: Dictionary, view: float) -> Dictionary:
	var encoded: Dictionary = _codec.encode(state, view)
	if not encoded.ok:
		return encoded
	var expected: Dictionary = _codec.decode(encoded.data)
	if not expected.ok:
		return expected
	var primary_path: String = _root.path_join(PRIMARY)
	var backup_path: String = _root.path_join(BACKUP)
	var pending_path: String = _root.path_join(PENDING)
	if FileAccess.file_exists(pending_path) or DirAccess.dir_exists_absolute(pending_path):
		return _failure("An interrupted checkpoint is preserved. Use a portable export before file recovery.")
	var had_primary: bool = FileAccess.file_exists(primary_path)
	var had_backup: bool = FileAccess.file_exists(backup_path)
	var previous: Dictionary = _read(PRIMARY) if had_primary else {}
	if (had_primary and not previous.ok) or (had_backup and not _read(BACKUP).ok):
		return _failure("An unreadable checkpoint was preserved. Use a portable export before file recovery.")
	var file: FileAccess = FileAccess.open(pending_path, FileAccess.WRITE)
	if not file:
		return _failure("Could not stage checkpoint. Previous files kept.")
	var wrote: bool = file.store_string(encoded.data)
	file.flush()
	var flush_error: Error = file.get_error()
	file.close()
	var staged: Dictionary = _read(PENDING)
	if not wrote or flush_error != OK or not staged.ok \
			or staged.state != expected.state or staged.angle != expected.angle:
		DirAccess.remove_absolute(pending_path)
		return _failure("Staged checkpoint failed validation. Previous files kept.")

	if had_primary:
		# Existing primary remains usable if clearing the older backup fails.
		if had_backup and DirAccess.remove_absolute(backup_path) != OK:
			DirAccess.remove_absolute(pending_path)
			return _failure("Could not prepare the backup. Current checkpoint kept.")
		if DirAccess.rename_absolute(primary_path, backup_path) != OK:
			DirAccess.remove_absolute(pending_path)
			return _failure("Could not rotate the backup. Current checkpoint kept.")
		var backup: Dictionary = _read(BACKUP)
		if not backup.ok or backup.state != previous.state or backup.angle != previous.angle:
			return _failure("Backup verification failed. Recovery files were preserved.")

	# With or without an old primary, the destination is now unoccupied.
	if DirAccess.rename_absolute(pending_path, primary_path) != OK:
		return _failure("Could not install the checkpoint. Recovery files were preserved.")
	var written: Dictionary = _read(PRIMARY)
	if not written.ok or written.state != expected.state or written.angle != expected.angle:
		return _failure("Could not verify the installed checkpoint. Previous backup was kept.")
	return {"ok": true}
