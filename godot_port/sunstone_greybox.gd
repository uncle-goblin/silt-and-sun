extends Control
## Untextured player adapter. All progression belongs to the native domain rules.

const Navigation = preload("res://dungeon_navigation.gd")
const Puzzles = preload("res://dungeon_puzzles.gd")
const Save = preload("res://dungeon_save.gd")
const Checkpoint = preload("res://native_checkpoint.gd")
const Compass = preload("res://view_compass.gd")
const ArtPreview = preload("res://relic_art_preview.gd")
const ROOM_NAMES: Dictionary = {"court": "Amber Court", "gallery": "Jade Gallery", "vault": "Sunstone Vault"}
const PROP_NAMES: Dictionary = {
	"amber": "Amber reliquary", "jade": "Jade vessel", "seal": "Linked seal",
	"pillar": "Stone pillar", "treasure": "Sunstone", "keepsake": "Hidden keepsake"
}
const PROP_MARKS: Dictionary = {
	"amber": "Amber", "jade": "Jade", "seal": "Seal",
	"pillar": "Pillar", "treasure": "Prize", "keepsake": "Secret"
}
const MARKS: Array[String] = ["diamond", "peak", "ring"]
const ROTATION_STEP: float = 45.0
const STICK_STEP_THRESHOLD: float = 0.65
const STICK_RESET_THRESHOLD: float = 0.30
# Presentation only. The board still gets its roles from the existing walk and
# inspection checks, so a styled tile never makes a hidden prop discoverable.
const ROOM_TILE_PALETTES: Dictionary = {
	"court": ["#34231d", "#74513a", "#8a6246", "#66432a", "#e7ae62"],
	"gallery": ["#192824", "#2d5547", "#396456", "#28493e", "#91d6b1"],
	"vault": ["#2c231e", "#635236", "#746540", "#56432a", "#f0ca70"]
}
const TILE_ROLES: Array[String] = ["wall", "floor", "floor_alt", "walked", "object", "door", "locked", "player", "selected"]

const CUE_RATE: int = 22050
const SAFE_X: int = 64
const SAFE_Y: int = 36

var _navigation: Navigation
var _puzzles: Puzzles
var _save: Save
var _checkpoint: Checkpoint
var _checkpoint_action: String = ""
var _checkpoint_status: Label
var _confirm_checkpoint_button: Button
var checkpoint_root_override: String = "" # Test fixture injection; not a game setting.
var _geometry: Dictionary = {}
var _state: Dictionary = {}
var _view: float = 0.0
var _compass: Compass
var _view_picker: OptionButton
var _view_heading: Label
var _board_buttons: Dictionary = {}
var _board_styles: Dictionary = {}
var _board_palette_room: String = ""
var _prop_tiles: Dictionary = {}
var _target_hint: Label
var _art_preview: ArtPreview
var _art_notice: Label
var _pad_hint: Label
var _pinned_status: Label
var _play_scroll: ScrollContainer
var _pad_journal_panel: PanelContainer
var _pad_journal_text: Label
var _pad_journal_title: Label
var _cue_button: Button
var _cues_enabled: bool = false
var _cue_player: AudioStreamPlayer
var _cue_cache: Dictionary = {}
var _replay_button: Button
var _journal_back_button: Button
var _replay_confirm_row: HBoxContainer
var _restart_button: Button
var _replay_pending: bool = false
var _pad_slot: int = -1
var _pad_journal: bool = false
var _move_sticks: Dictionary = {}
var _move_stick_latches: Dictionary = {}
var _prop_ids: Array[String] = []
var _door_ids: Array[String] = []
var _mark_controls: Dictionary = {}
var _header: Label
var _objective: Label
var _status: Label
var _journal: Label
var _seal_panel: VBoxContainer
var _prop_picker: OptionButton
var _door_picker: OptionButton
var _inspect_button: Button
var _approach_button: Button
var _door_button: Button
var _ready_for_input: bool = false
var _save_panel: VBoxContainer
var _save_code: TextEdit
var _save_notice: Label


func _ready() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://dungeon_geometry.json"))
	if not data is Dictionary or int(data.get("schema", 0)) != 1:
		var failure: Label = Label.new()
		failure.text = "Could not load the Sunstone dungeon geometry."
		add_child(failure)
		return
	_geometry = data
	_navigation = Navigation.new(_geometry)
	_puzzles = Puzzles.new(_navigation)
	_save = Save.new(_navigation)
	_checkpoint = Checkpoint.new(_save, checkpoint_root_override)
	_cue_player = AudioStreamPlayer.new()
	_cue_player.volume_db = -8.0
	add_child(_cue_player)
	_build_interface()
	_reset()
	_ready_for_input = true


func _label(parent: Node, content: String, size: int = 17) -> Label:
	var label: Label = Label.new()
	label.text = content
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label


func _button(parent: Node, title: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = title
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _build_interface() -> void:
	var outer: MarginContainer = MarginContainer.new()
	add_child(outer)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", SAFE_X)
	outer.add_theme_constant_override("margin_right", SAFE_X)
	outer.add_theme_constant_override("margin_top", SAFE_Y)
	outer.add_theme_constant_override("margin_bottom", SAFE_Y)
	var safe_frame: VBoxContainer = VBoxContainer.new()
	safe_frame.name = "TombSafeFrame"
	safe_frame.add_theme_constant_override("separation", 12)
	outer.add_child(safe_frame)
	_play_scroll = ScrollContainer.new()
	_play_scroll.name = "TombPlayScroll"
	_play_scroll.follow_focus = true
	_play_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	safe_frame.add_child(_play_scroll)
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_scroll.add_child(columns)

	var board_column: VBoxContainer = VBoxContainer.new()
	board_column.custom_minimum_size.x = 485.0
	columns.add_child(board_column)
	_label(board_column, "Silt & Sun · The Sunstone Expedition", 27)
	_objective = _label(board_column, "", 17)
	_objective.name = "TombObjective"
	_objective.add_theme_color_override("font_color", Color("#ffda87"))
	_header = _label(board_column, "", 21)
	_label(board_column, "North-up map. Click a floor tile to move, or an object to approach it.")
	var board: GridContainer = GridContainer.new()
	board.columns = 9
	board_column.add_child(board)
	board.name = "TombBoard"
	for y: int in range(-4, 5):
		for x: int in range(-4, 5):
			var tile: Vector2i = Vector2i(x, y)
			var cell: Button = _button(board, "", _activate_tile.bind(tile))
			cell.custom_minimum_size = Vector2(50, 34)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.name = "Tile_%d_%d" % [x + 4, y + 4]
			_board_buttons[tile] = cell
	_label(board_column, "P: player · D: doorway · X: locked · Amber/Jade: clue")
	var view_row: HBoxContainer = HBoxContainer.new()
	board_column.add_child(view_row)
	var turn_left: Button = _button(view_row, "Rotate left (Q)", _turn.bind(-ROTATION_STEP))
	turn_left.name = "TombRotateLeft"
	var turn_right: Button = _button(view_row, "Rotate right (E)", _turn.bind(ROTATION_STEP))
	turn_right.name = "TombRotateRight"
	_restart_button = _button(view_row, "Restart expedition", _restart_or_replay)

	var orientation: HBoxContainer = HBoxContainer.new()
	board_column.add_child(orientation)
	_compass = Compass.new()
	_compass.name = "TombViewCompass"
	orientation.add_child(_compass)
	var view_details: VBoxContainer = VBoxContainer.new()
	view_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	orientation.add_child(view_details)
	_view_heading = _label(view_details, "", 16)
	_view_heading.name = "TombViewHeading"
	_view_picker = OptionButton.new()
	_view_picker.name = "TombViewPicker"
	for index: int in range(Compass.HEADINGS.size()):
		_view_picker.add_item("%s · %d°" % [Compass.HEADINGS[index], index * int(ROTATION_STEP)])
	_view_picker.add_item("Custom angle")
	_view_picker.set_item_disabled(Compass.HEADINGS.size(), true)
	_view_picker.item_selected.connect(_on_view_selected)
	view_details.add_child(_view_picker)
	_label(view_details, "Only the inspection view turns. North is always at the top of the map.", 14)

	var side: VBoxContainer = VBoxContainer.new()
	side.custom_minimum_size.x = 420.0
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(side)
	_label(side, "Field journal", 24)
	_journal = _label(side, "")
	_status = _label(side, "", 18)
	_status.name = "TombStatus"
	_label(side, "Doorways", 21)
	_door_picker = OptionButton.new()
	side.add_child(_door_picker)
	_door_button = _button(side, "Approach or enter doorway", _use_selected_door)

	_label(side, "Objects", 21)
	_prop_picker = OptionButton.new()
	_prop_picker.name = "TombObjectPicker"
	_prop_picker.item_selected.connect(_on_prop_selected)
	side.add_child(_prop_picker)
	_target_hint = _label(side, "", 15)
	_target_hint.name = "TombTargetHint"
	var object_row: HBoxContainer = HBoxContainer.new()
	side.add_child(object_row)
	_approach_button = _button(object_row, "Approach selected", _approach_prop)
	_inspect_button = _button(object_row, "Inspect selected (Space)", _inspect_prop)
	_inspect_button.name = "TombInspect"
	var art_row: HBoxContainer = HBoxContainer.new()
	side.add_child(art_row)
	_art_preview = ArtPreview.new()
	_art_preview.name = "TombArtPreview"
	_art_preview.configure_asset_root()
	art_row.add_child(_art_preview)
	_art_notice = _label(art_row, "", 14)
	_art_notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_art_notice.name = "TombArtNotice"

	_seal_panel = VBoxContainer.new()
	_label(_seal_panel, "Linked seal: copy each rubbing's three marks", 18)
	side.add_child(_seal_panel)
	for id: String in ["amber", "jade"]:
		var row: HBoxContainer = HBoxContainer.new()
		_seal_panel.add_child(row)
		_label(row, str(PROP_NAMES[id]) + ":", 16)
		var options: Array[OptionButton] = []
		for i: int in range(3):
			var choice: OptionButton = OptionButton.new()
			choice.add_item("—")
			choice.tooltip_text = "%s position %d" % [id.capitalize(), i + 1]
			for mark: String in MARKS:
				choice.add_item(mark)
			row.add_child(choice)
			options.append(choice)
		_mark_controls[id] = options
	_button(_seal_panel, "Submit marks at seal", _submit_seal)
	var toggle: Button = _button(side, "Portable save tools", _toggle_save_panel)
	toggle.name = "PortableSaveToggle"
	_save_panel = VBoxContainer.new()
	_save_panel.hide()
	side.add_child(_save_panel)
	_label(_save_panel, "Copy exported JSON somewhere safe, or paste a browser v1 save. Nothing is stored automatically.", 15)
	_save_code = TextEdit.new()
	_save_code.name = "PortableSaveCode"
	_save_code.custom_minimum_size.y = 105.0
	_save_code.placeholder_text = "Paste a Silt & Sun v1 save here"
	_save_panel.add_child(_save_code)
	var save_row: HBoxContainer = HBoxContainer.new()
	_save_panel.add_child(save_row)
	var export_button: Button = _button(save_row, "Export current", _export_portable)
	export_button.name = "PortableSaveExport"
	var import_button: Button = _button(save_row, "Import pasted save", _import_portable)
	import_button.name = "PortableSaveImport"
	_save_notice = _label(_save_panel, "", 15)
	_save_notice.name = "PortableSaveNotice"

	_label(side, "Offline checkpoint (one slot)", 16)
	var checkpoint_row: HBoxContainer = HBoxContainer.new()
	side.add_child(checkpoint_row)
	_button(checkpoint_row, "Save…", _request_checkpoint.bind("save"))
	_button(checkpoint_row, "Resume…", _request_checkpoint.bind("load"))
	_confirm_checkpoint_button = _button(checkpoint_row, "Confirm", _confirm_checkpoint)
	_confirm_checkpoint_button.disabled = true
	_checkpoint_status = _label(side, "", 14)
	_checkpoint_status.name = "TombCheckpointStatus"
	_build_tv_panels(safe_frame)


func _build_tv_panels(frame: VBoxContainer) -> void:
	_pad_journal_panel = PanelContainer.new()
	_pad_journal_panel.name = "TombPadJournal"
	_pad_journal_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pad_journal_panel.add_theme_stylebox_override("panel", _tv_background())
	_pad_journal_panel.hide()
	frame.add_child(_pad_journal_panel)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	_pad_journal_panel.add_child(content)
	_pad_journal_title = _label(content, "Field journal", 30)
	_pad_journal_title.name = "TombResultsTitle"
	_pad_journal_text = _label(content, "", 23)
	_pad_journal_text.name = "TombPinnedJournalText"
	_label(content, "Your room, view and current puzzle stay unchanged while you read.", 18)
	_replay_button = _button(content, "Replay expedition…", _request_replay)
	_replay_button.name = "TombRequestReplay"
	var journal_actions: HBoxContainer = HBoxContainer.new()
	content.add_child(journal_actions)
	_journal_back_button = _button(journal_actions, "Back to expedition", _close_journal)
	_cue_button = _button(journal_actions, "Sound cues: off", _toggle_cues)
	_journal_back_button.name = "TombCloseJournal"
	_replay_confirm_row = HBoxContainer.new()
	_replay_confirm_row.name = "TombReplayConfirmation"
	content.add_child(_replay_confirm_row)
	_button(_replay_confirm_row, "Start new expedition", _confirm_replay)
	_button(_replay_confirm_row, "Keep this expedition", _cancel_replay)

	var strip: PanelContainer = PanelContainer.new()
	strip.name = "TombControllerStrip"
	strip.custom_minimum_size.y = 104.0
	strip.add_theme_stylebox_override("panel", _tv_background())
	frame.add_child(strip)
	var feedback: VBoxContainer = VBoxContainer.new()
	feedback.add_theme_constant_override("separation", 4)
	strip.add_child(feedback)
	_pinned_status = _label(feedback, "", 19)
	_pinned_status.name = "TombPinnedStatus"
	_pinned_status.add_theme_color_override("font_color", Color("#ffda87"))
	_pad_hint = _label(feedback, "", 18)
	_pad_hint.name = "TombGamepadHint"


func _tv_background() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color("#192833")
	box.border_color = Color("#577284")
	box.set_border_width_all(1)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 10.0
	box.content_margin_bottom = 10.0
	return box


func _toggle_save_panel() -> void:
	_save_panel.visible = not _save_panel.visible


func _export_portable() -> void:
	var encoded: Dictionary = _save.encode(_state, _view)
	if not encoded.ok:
		_save_notice.text = str(encoded.error) + " Existing text was kept."
		return
	_save_code.text = str(encoded.data)
	_save_notice.text = "Export ready. Copy the entire JSON to keep a backup."


func _import_portable() -> void:
	var decoded: Dictionary = _save.decode(_save_code.text)
	if not decoded.ok:
		_save_notice.text = str(decoded.error) + " Current expedition was kept."
		return
	# Commit only after a validated replacement is available.
	_install_loaded(decoded)
	_message("Imported expedition. Continue from the restored chamber.")
	_save_notice.text = "Imported v1 save. Room, view and expedition progress restored."


func _install_loaded(decoded: Dictionary) -> void:
	_replay_pending = false
	_state = decoded.state
	_view = decoded.angle
	_pad_slot = -1
	_pad_journal = false
	_checkpoint_action = ""
	_confirm_checkpoint_button.disabled = true
	_reset_marks()
	_refresh()


func _request_checkpoint(action: String) -> void:
	_checkpoint_action = action
	_confirm_checkpoint_button.disabled = false
	_checkpoint_status.text = (
		"Confirm save: the previous valid checkpoint is kept as a backup." if action == "save"
		else "Confirm resume: replace current progress with the latest readable checkpoint."
	)
	_sync_pad_hint()


func _cancel_checkpoint() -> void:
	_checkpoint_action = ""
	_confirm_checkpoint_button.disabled = true
	_checkpoint_status.text = "Checkpoint action canceled."
	_sync_pad_hint()


func _confirm_checkpoint() -> void:
	var action: String = _checkpoint_action
	if action.is_empty():
		return
	_checkpoint_action = ""
	_confirm_checkpoint_button.disabled = true
	if action == "save":
		var saved: Dictionary = _checkpoint.write_checkpoint(_state, _view)
		_checkpoint_status.text = "Offline checkpoint saved." if saved.ok else str(saved.error)
	else:
		var resume: Dictionary = _checkpoint.read_checkpoint()
		if resume.ok:
			_install_loaded(resume)
			_checkpoint_status.text = ("Resumed from the previous valid backup." if resume.recovered
				else "Offline checkpoint restored.")
			_message("Continue from the restored chamber.")
		else:
			_checkpoint_status.text = str(resume.error) + " Current expedition kept."
	_sync_pad_hint()


func _close_journal() -> void:
	if not _checkpoint_action.is_empty():
		_cancel_checkpoint()
	_replay_pending = false
	_pad_journal = false
	_sync_pad_hint()


func _restart_or_replay() -> void:
	if _state.collected:
		_request_replay()
	else:
		_reset()


func _request_replay() -> void:
	if not _state.collected or not _checkpoint_action.is_empty():
		return
	_pad_journal = true
	_replay_pending = true
	_sync_pad_hint()


func _cancel_replay() -> void:
	_replay_pending = false
	_sync_pad_hint()


func _confirm_replay() -> void:
	if _replay_pending and _state.collected:
		_reset()


func _reset_marks() -> void:
	for sequence: Array in _mark_controls.values():
		for choice: OptionButton in sequence:
			choice.select(0)


func _reset() -> void:
	_replay_pending = false
	_play_scroll.scroll_vertical = 0
	_state = _navigation.reset()
	_view = 0.0
	_pad_slot = -1
	_pad_journal = false
	_checkpoint_action = ""
	_confirm_checkpoint_button.disabled = true
	_checkpoint_status.text = ""
	_reset_marks()
	_message("Start with the Amber reliquary. Approach it, then inspect the carving.")
	_refresh()


func _message(value: String) -> void:
	_status.text = value
	_sync_pad_hint()


func _activate_tile(tile: Vector2i) -> void:
	var id: String = str(_prop_tiles.get(tile, ""))
	if id.is_empty():
		_walk_to(tile)
		return
	var selected: int = _prop_ids.find(id)
	if selected < 0:
		return
	_prop_picker.select(selected)
	_approach_prop()
	# A target that was already within reach may not have moved the player.
	_refresh()


func _on_prop_selected(_index: int) -> void:
	_refresh()


func _walk_to(tile: Vector2i) -> void:
	var path: Variant = _navigation.route(_state, tile)
	if path == null:
		_message("That tile is blocked. Pick a neighboring floor tile.")
		return
	for step_tile: Vector2i in path:
		_state = _navigation.step(_state, step_tile)
	_refresh()


func _walk_one(direction: Vector2i) -> void:
	var player: Vector2i = _state.player
	var next: Dictionary = _navigation.step(_state, player + direction)
	if next == _state:
		_message("The path is blocked in that direction.")
		return
	_state = next
	_refresh()


func _turn(amount: float) -> void:
	_view = _navigation.normalize_view(_view + amount)
	_refresh()


func _on_view_selected(index: int) -> void:
	if index < 0 or index >= Compass.HEADINGS.size():
		return
	_view = float(index) * ROTATION_STEP
	_refresh()


func _sync_view_controls() -> void:
	_compass.show_view(_view)
	var display_angle: float = fposmod(roundf(_view * 10.0) / 10.0, 360.0)
	_view_heading.text = "Inspection view: %s · %.1f°" % [Compass.heading(_view), display_angle]
	var index: int = Compass.heading_index(_view)
	var snapped: float = float(index) * ROTATION_STEP
	var exact: bool = is_equal_approx(_view, snapped)
	# Indicator sync never rewrites an imported angle or emits a command.
	_view_picker.set_item_disabled(Compass.HEADINGS.size(), exact)
	_view_picker.select(index if exact else Compass.HEADINGS.size())


func _use_selected_door() -> void:
	var index: int = _door_picker.selected
	if index < 0 or index >= _door_ids.size():
		return
	for door: Array in _navigation.doors(_state):
		if door[0] != _door_ids[index]:
			continue
		if door[6] and not _state.opened:
			_message("This doorway needs the linked seal.")
			return
		var tile: Vector2i = Vector2i(int(door[1]), int(door[2]))
		if _state.player != tile:
			_walk_to(tile)
			if _state.player == tile:
				_message("At the doorway. Use the doorway control again or press Enter.")
			return
		_enter(str(door[0]))
		return


func _enter(door_id: String) -> void:
	var out: Dictionary = _navigation.enter(_state, door_id)
	if out.result == "entered":
		_state = out.state
		_message("Entered " + str(ROOM_NAMES[_state.room]) + ".")
		_refresh()
	else:
		_message("Doorway: " + str(out.result).replace("-", " ") + ".")


func _selected_prop() -> String:
	var index: int = _prop_picker.selected
	return _prop_ids[index] if index >= 0 and index < _prop_ids.size() else ""


func _approach_prop() -> void:
	var id: String = _selected_prop()
	if id.is_empty():
		return
	if _navigation.near(_state, id):
		_message("In range of " + str(PROP_NAMES[id]) + ". Inspect it now.")
		return
	var probe: Dictionary = _state.duplicate()
	var best: int = 1000
	var chosen: Vector2i = _state.player
	for key: Vector2i in _board_buttons:
		probe.player = key
		if not _navigation.near(probe, id):
			continue
		var route: Variant = _navigation.route(_state, key)
		if route != null and route.size() < best:
			best = route.size()
			chosen = key
	if best == 1000:
		_message("No reachable inspection tile here.")
		return
	_walk_to(chosen)
	_message("In range of " + str(PROP_NAMES[id]) + ". Inspect it now.")


func _toggle_cues() -> void:
	if _replay_pending or not _checkpoint_action.is_empty():
		return
	_cues_enabled = not _cues_enabled
	_cue_button.text = "Sound cues: on" if _cues_enabled else "Sound cues: off"
	if not _cues_enabled:
		_cue_player.stop()
	_sync_pad_hint()


func _play_cue(cue: String) -> void:
	if not _cues_enabled:
		return
	if not _cue_cache.has(cue):
		var notes: Array = [440.0, 660.0]
		if cue == "seal":
			notes = [349.23, 523.25, 698.46]
		elif cue == "sunstone":
			notes = [392.0, 493.88, 587.33, 783.99]
		var frames: int = roundi(0.095 * CUE_RATE)
		var data: PackedByteArray = PackedByteArray()
		data.resize(frames * notes.size() * 2)
		for index: int in range(notes.size()):
			var pitch: float = float(notes[index])
			for frame: int in range(frames):
				var t: float = float(frame) / float(CUE_RATE)
				var fraction: float = float(frame) / float(frames - 1)
				var envelope: float = minf(fraction * 10.0, 1.0) * pow(1.0 - fraction, 2.0)
				var wave: float = sin(TAU * pitch * t) + 0.18 * sin(TAU * pitch * t * 2.0)
				data.encode_s16((index * frames + frame) * 2, roundi(4600.0 * wave * envelope))
		var stream: AudioStreamWAV = AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = CUE_RATE
		stream.data = data
		_cue_cache[cue] = stream
	_cue_player.stop()
	_cue_player.stream = _cue_cache[cue] as AudioStreamWAV
	_cue_player.play()


func _inspect_prop() -> void:
	var id: String = _selected_prop()
	if id.is_empty():
		return
	var previous: Dictionary = _state
	# This untextured test has no sprite occlusion; the domain still applies pose and range.
	var result: Dictionary = _puzzles.inspect(_state, id, _view, false)
	_state = result.state
	match result.result:
		"readable":
			if previous != _state:
				_play_cue("find")
			_message("Rubbing recorded in the journal: " + str(PROP_NAMES[id]) + ".")
		"wrong-side":
			_message("The carving faces away. Rotate the view and inspect again.")
		"too-far":
			_message("Too far away. Use Approach selected or move closer.")
		"collected":
			if previous != _state:
				_play_cue("sunstone")
			_message("Expedition complete: you recovered the Sunstone!")
		"keepsake":
			if previous != _state:
				_play_cue("find")
			_message("Optional keepsake recovered.")
		"dial":
			var marks: int = int(_state.secrets.get("dial", 0))
			if marks == 3 and previous != _state:
				_play_cue("find")
				_message("Scarab recovered. A side passage is now open.")
			elif marks == 3:
				_message("The scarab passage is already open.")
			else:
				_message("Scarab marks %d / 3. Inspect at the seam, quarter turn, then opposite that turn." % marks)
		"seal":
			_message("Enter the marks from the two rubbings in journal order.")
		"pillar":
			_message("This pillar only blocks movement.")
		_:
			_message("Nothing visible to inspect from here.")
	_refresh()


func _submit_seal() -> void:
	if not _state.rubbings.amber or not _state.rubbings.jade:
		_message("Both rubbings are required before the marks can unlock the seal.")
		return
	if not _navigation.near(_state, "seal"):
		_message("Approach the linked seal before submitting the marks.")
		return
	var options: Dictionary = {}
	for id: String in _mark_controls:
		var values: Array = []
		for choice: OptionButton in _mark_controls[id]:
			values.append(choice.get_item_text(choice.selected))
		options[id] = values
	var next: Dictionary = _puzzles.submit(_state, options)
	if next == _state:
		_message("The seal did not open. Recheck the order in the journal.")
		return
	_state = next
	_pad_slot = -1
	_play_cue("seal")
	_message("Seal open. Enter the Sunstone Vault.")
	_refresh()


func _sync_picker(picker: OptionButton, old: Array[String], ids: Array[String], names: Array[String]) -> void:
	if old == ids and picker.item_count > 0:
		# The door label may change from locked to ready without changing its ID.
		var labels_match: bool = true
		for i: int in range(names.size()):
			if picker.get_item_text(i) != names[i]:
				labels_match = false
				break
		if labels_match:
			return
	var selected_id: String = old[picker.selected] if picker.selected >= 0 and picker.selected < old.size() else ""
	picker.clear()
	for title: String in names:
		picker.add_item(title)
	picker.disabled = ids.is_empty()
	if not ids.is_empty():
		picker.select(maxi(0, ids.find(selected_id)))


func _tile_style(fill: Color, trim: Color, width: int = 2) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = trim
	box.set_border_width_all(width)
	box.set_corner_radius_all(3)
	return box


func _ensure_room_palette(room: String) -> void:
	if _board_palette_room == room:
		return
	_board_palette_room = room
	var palette: Array = ROOM_TILE_PALETTES[room]
	var accent: Color = Color(str(palette[4]))
	var colors: Array[Color] = [
		Color(str(palette[0])), Color(str(palette[1])), Color(str(palette[2])),
		Color(str(palette[3])), accent.darkened(0.60), accent.darkened(0.67),
		Color("#6c302b"), Color("#174462"), Color("#6e4b20")
	]
	_board_styles.clear()
	for index: int in range(TILE_ROLES.size()):
		var role: String = TILE_ROLES[index]
		var fill: Color = colors[index]
		var trim: Color = fill.lightened(0.15)
		if index >= 4:
			trim = accent if role != "player" else Color("#9de2ff")
		_board_styles[role] = [
			_tile_style(fill, trim), _tile_style(fill.lightened(0.12), trim),
			_tile_style(fill.darkened(0.12), trim)
		]


func _paint_board_tile(cell: Button, role: String) -> void:
	if cell.has_meta("tomb_art_role") and cell.get_meta("tomb_art_role") == role \
			and cell.get_meta("tomb_art_room") == _board_palette_room:
		return
	var styles: Array = _board_styles[role]
	cell.add_theme_stylebox_override("normal", styles[0])
	cell.add_theme_stylebox_override("disabled", styles[0])
	cell.add_theme_stylebox_override("hover", styles[1])
	cell.add_theme_stylebox_override("pressed", styles[2])
	for field: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		cell.add_theme_color_override(field, Color("#fff2d7"))
	cell.set_meta("tomb_art_role", role)
	cell.set_meta("tomb_art_room", _board_palette_room)


func _next_objective() -> String:
	# Share the same broad objective in play and the journal without exposing
	# a solution, an unseen secret, or an inspectable angle.
	if _state.collected:
		return "Expedition complete. Check the journal or keep exploring."
	if _state.opened:
		return "Find and inspect the Sunstone." if _state.room == "vault" else "Enter the Sunstone Vault."
	if _state.rubbings.amber and _state.rubbings.jade:
		return "Use both rubbings to open the linked seal in Jade Gallery."
	if _state.rubbings.amber:
		return "Find and record the Jade rubbing in Jade Gallery."
	if _state.rubbings.jade:
		return "Find and record the Amber rubbing in Amber Court."
	return "Record the Amber rubbing in Amber Court."


func _refresh() -> void:
	_ensure_room_palette(str(_state.room))
	var progress: Dictionary = _puzzles.progress(_state)
	_header.text = str(ROOM_NAMES[_state.room])
	var objective: String = _next_objective()
	_objective.text = objective
	_restart_button.text = "Replay expedition…" if progress.mainComplete else "Restart expedition"
	_sync_view_controls()
	var notes: Array[String] = [
		"Chambers %d / 3 · Treasures %d / 4" % [progress.roomsVisited, progress.treasuresRecovered]
	]
	if _state.rubbings.amber:
		notes.append("Amber: " + " / ".join(PackedStringArray(Puzzles.ANSWERS.amber)))
	if _state.rubbings.jade:
		notes.append("Jade: " + " / ".join(PackedStringArray(Puzzles.ANSWERS.jade)))
	if progress.mainComplete:
		notes.append("Expedition complete. Optional treasures are still available." if not progress.collectionComplete
			else "Expedition complete. All treasures recovered.")
	else:
		notes.append(objective)
	_journal.text = "\n".join(PackedStringArray(notes))
	_seal_panel.visible = _state.room == "gallery" and not _state.opened

	var ids: Array[String] = []
	var names: Array[String] = []
	var door_tiles: Dictionary = {}
	for door: Array in _navigation.doors(_state):
		var locked: bool = bool(door[6]) and not _state.opened
		ids.append(str(door[0]))
		names.append(("Locked: " if locked else "") + ("Hidden passage: " if str(door[0]).begins_with("secret-") else "")
			+ str(ROOM_NAMES[door[3]]))
		door_tiles[Vector2i(int(door[1]),int(door[2]))] = "X" if locked else "D"
	_sync_picker(_door_picker, _door_ids, ids, names)
	_door_ids = ids
	_door_button.disabled = ids.is_empty()

	var props: Array[String] = []
	var prop_names: Array[String] = []
	_prop_tiles.clear()
	for row: Array in _geometry.rooms[_state.room].props:
		var id: String = str(row[0])
		if _navigation.inspection_guard(_state, id, _view) == "unavailable":
			continue
		var name: String = str(PROP_NAMES[id])
		props.append(id)
		prop_names.append(name)
		_prop_tiles[Vector2i(int(row[1]),int(row[2]))] = id
	_sync_picker(_prop_picker, _prop_ids, props, prop_names)
	_prop_ids = props
	var selected_prop: String = _selected_prop()
	_sync_art(selected_prop)
	_approach_button.disabled = selected_prop.is_empty()
	_inspect_button.disabled = selected_prop.is_empty()
	if selected_prop.is_empty():
		_target_hint.text = "No object selected."
	elif _navigation.near(_state, selected_prop):
		_target_hint.text = "Target: %s · in reach. Inspect; rotate the view if needed." % PROP_NAMES[selected_prop]
	else:
		_target_hint.text = "Target: %s · approach before inspecting." % PROP_NAMES[selected_prop]

	for tile: Vector2i in _board_buttons:
		var cell: Button = _board_buttons[tile]
		var floor_clear: bool = _navigation.clear(tile, tile, _state)
		var visited: bool = _state.visits[_state.room].has("%d,%d" % [tile.x, tile.y])
		var id: String = str(_prop_tiles.get(tile, ""))
		var selected: bool = not id.is_empty() and id == selected_prop
		var label: String = str(PROP_MARKS[id]) if not id.is_empty() else str(door_tiles.get(tile, "·" if visited else ""))
		cell.text = ("P" if tile == _state.player else label) + ("*" if selected else "")
		# A solid target is clickable as an object, never as a walk destination.
		cell.disabled = id.is_empty() and not floor_clear
		var role: String = "floor" if (tile.x + tile.y) % 2 == 0 else "floor_alt"
		if not floor_clear:
			role = "wall"
		if visited and floor_clear:
			role = "walked"
		if door_tiles.has(tile):
			role = "locked" if door_tiles[tile] == "X" else "door"
		if not id.is_empty():
			role = "selected" if selected else "object"
		if tile == _state.player:
			role = "player"
		_paint_board_tile(cell, role)
		cell.tooltip_text = "Approach %s%s" % [PROP_NAMES[id], " (selected)" if selected else ""] if not id.is_empty() else (
			"Tile %d, %d%s" % [tile.x, tile.y, " · " + label if not label.is_empty() else ""]
		)
	_sync_pad_hint()


func _sync_art(selected_prop: String) -> void:
	# Reliefs remain hidden until the domain has recorded the rubbing. Preview art
	# may never substitute for proximity, view-angle checks, or inspection.
	var revealed: bool = true
	if selected_prop == "amber" or selected_prop == "jade":
		revealed = bool(_state.rubbings[selected_prop])
	_art_preview.show_prop(selected_prop, str(_state.room), _view, revealed)
	var art: Dictionary = _art_preview.preview_state()
	var caption: String = ""
	match art.status:
		"ready": caption = "%s\nSource art · %d atlas layers" % [PROP_NAMES[selected_prop], art.layers]
		"hidden": caption = "Read the carving to reveal its artwork."
		"missing": caption = "Source atlas unavailable. You can still inspect the object."
		_: caption = "Select an object to preview its source artwork."
	if _art_notice.text != caption:
		_art_notice.text = caption


func _can_edit_pad_seal() -> bool:
	return _state.room == "gallery" and not _state.opened and _selected_prop() == "seal" \
		and _state.rubbings.amber and _state.rubbings.jade and _navigation.near(_state, "seal")


func _pad_choice(index: int) -> OptionButton:
	var group: String = "amber" if index < 3 else "jade"
	return _mark_controls[group][index % 3]


func _sync_pad_hint() -> void:
	if _pad_slot >= 0 and not _can_edit_pad_seal():
		_pad_slot = -1
	for index: int in range(6):
		_pad_choice(index).modulate = Color("#ffda87") if _pad_slot == index else Color.WHITE
	_play_scroll.visible = not _pad_journal
	_pad_journal_panel.visible = _pad_journal
	var complete: bool = bool(_state.collected)
	_pad_journal_title.text = "Expedition complete" if complete else "Field journal"
	_replay_button.visible = complete and not _replay_pending and _checkpoint_action.is_empty()
	_journal_back_button.visible = not _replay_pending
	_cue_button.visible = not _replay_pending
	_cue_button.disabled = not _checkpoint_action.is_empty()
	_replay_confirm_row.visible = _replay_pending
	if _pad_journal:
		_pad_journal_text.text = _journal.text
		if _replay_pending:
			_pinned_status.text = "Start another expedition? Your offline checkpoint and exported codes won't change."
			_pad_hint.text = "Replay · A: confirm · B/Menu: keep this expedition"
		else:
			var commands: String = ("A: confirm · B: cancel" if not _checkpoint_action.is_empty()
				else "X: save · Y: resume · Menu/B: return to movement")
			if _checkpoint_action.is_empty():
				commands += " · RB: sound " + ("on" if _cues_enabled else "off")
			if complete and _checkpoint_action.is_empty():
				commands += " · LB: replay"
			_pinned_status.text = "Field journal · Offline checkpoint" if _checkpoint_status.text.is_empty() else _checkpoint_status.text
			_pad_hint.text = "Journal · " + commands
	elif _pad_slot >= 0:
		_pinned_status.text = _status.text
		var choice: OptionButton = _pad_choice(_pad_slot)
		var group: String = "Amber" if _pad_slot < 3 else "Jade"
		_pad_hint.text = "Seal · %s mark %d: %s\nD-pad ←/→: slot · ↑/↓: mark · A: submit · B: exit" % [
			group, _pad_slot % 3 + 1, choice.get_item_text(choice.selected)
		]
	else:
		_pinned_status.text = _status.text
		_pad_hint.text = "Controller: D-pad/left stick moves · A approaches/inspects · X selects object\nY selects doorway · B approaches/enters · LB/RB turn · Menu reads journal"
		if complete:
			_pad_hint.text = "Sunstone recovered · Menu: results and replay\nD-pad/left stick moves · A inspects · X selects object · Y/B: doorways · LB/RB turn"


func _pad_next(picker: OptionButton, count: int) -> void:
	if count > 0:
		picker.select(posmod(picker.selected + 1, count))
	_refresh()


func _pad_primary() -> void:
	var id: String = _selected_prop()
	if id.is_empty():
		return
	if not _navigation.near(_state, id):
		_approach_prop()
		return
	if _can_edit_pad_seal():
		_pad_slot = 0
		_message("Choose six marks from the journal. Press A to submit after entering all six.")
		_sync_pad_hint()
		return
	_inspect_prop()


func _pad_shift_mark(change: int) -> void:
	var choice: OptionButton = _pad_choice(_pad_slot)
	choice.select(posmod(choice.selected + change, choice.item_count))
	_sync_pad_hint()


func _pad_edit(event: InputEventJoypadButton) -> void:
	if event.is_action_pressed("tomb_accept"):
		_submit_seal()
	elif event.is_action_pressed("tomb_door"):
		_pad_slot = -1
		_message("Exited seal entry. The marks remain as a draft.")
	elif event.is_action_pressed("tomb_left"):
		_pad_slot = posmod(_pad_slot - 1, 6)
	elif event.is_action_pressed("tomb_right"):
		_pad_slot = posmod(_pad_slot + 1, 6)
	elif event.is_action_pressed("tomb_up"):
		_pad_shift_mark(1)
	elif event.is_action_pressed("tomb_down"):
		_pad_shift_mark(-1)
	_sync_pad_hint()


func _pad_stick_motion(event: InputEventJoypadMotion) -> void:
	if event.axis != JOY_AXIS_LEFT_X and event.axis != JOY_AXIS_LEFT_Y:
		return
	# Latch per controller until it returns to neutral. Holding the stick
	# never walks through multiple puzzle tiles or leaks out of the journal.
	var axes: Vector2 = _move_sticks.get(event.device, Vector2.ZERO)
	if event.axis == JOY_AXIS_LEFT_X:
		axes.x = event.axis_value
	else:
		axes.y = event.axis_value
	_move_sticks[event.device] = axes
	get_viewport().set_input_as_handled()
	var magnitude: float = maxf(absf(axes.x), absf(axes.y))
	if magnitude <= STICK_RESET_THRESHOLD:
		_move_stick_latches.erase(event.device)
		return
	if magnitude < STICK_STEP_THRESHOLD or _move_stick_latches.has(event.device):
		return
	_move_stick_latches[event.device] = true
	if _pad_journal or _pad_slot >= 0 or _replay_pending or _save_code.has_focus():
		return
	if absf(axes.x) >= absf(axes.y):
		_walk_one(Vector2i(1 if axes.x > 0.0 else -1, 0))
	else:
		_walk_one(Vector2i(0, 1 if axes.y > 0.0 else -1))


func _input(event: InputEvent) -> void:
	if not _ready_for_input:
		return
	if event is InputEventJoypadMotion:
		_pad_stick_motion(event as InputEventJoypadMotion)
		return
	# Only consume the gamepad actions we own. Keyboard and mouse stay on their
	# original paths, and the controls do not rely on engine-default GUI focus.
	if not event is InputEventJoypadButton or not event.pressed:
		return
	var mapped: bool = false
	for action: StringName in [
		&"tomb_up", &"tomb_down", &"tomb_left", &"tomb_right", &"tomb_accept",
		&"tomb_door", &"tomb_target_next", &"tomb_door_next", &"tomb_view_left",
		&"tomb_view_right", &"tomb_journal"
	]:
		if event.is_action_pressed(action):
			mapped = true
			break
	if not mapped:
		return
	get_viewport().set_input_as_handled()
	if _replay_pending:
		if event.is_action_pressed("tomb_accept"):
			_confirm_replay()
		elif event.is_action_pressed("tomb_door") or event.is_action_pressed("tomb_journal"):
			_cancel_replay()
		return
	if event.is_action_pressed("tomb_journal"):
		if _pad_journal and not _checkpoint_action.is_empty():
			_cancel_checkpoint()
		_pad_journal = not _pad_journal
		_sync_pad_hint()
		return
	if _pad_journal:
		if event.is_action_pressed("tomb_door"):
			if not _checkpoint_action.is_empty():
				_cancel_checkpoint()
			else:
				_pad_journal = false
				_sync_pad_hint()
		elif event.is_action_pressed("tomb_target_next"):
			_request_checkpoint("save")
		elif event.is_action_pressed("tomb_door_next"):
			_request_checkpoint("load")
		elif event.is_action_pressed("tomb_accept"):
			_confirm_checkpoint()
		elif event.is_action_pressed("tomb_view_right"):
			_toggle_cues()
		elif event.is_action_pressed("tomb_view_left") and _state.collected:
			_request_replay()
		return
	if _pad_slot >= 0:
		_pad_edit(event as InputEventJoypadButton)
		return
	if event.is_action_pressed("tomb_up"):
		_walk_one(Vector2i(0, -1))
	elif event.is_action_pressed("tomb_down"):
		_walk_one(Vector2i(0, 1))
	elif event.is_action_pressed("tomb_left"):
		_walk_one(Vector2i(-1, 0))
	elif event.is_action_pressed("tomb_right"):
		_walk_one(Vector2i(1, 0))
	elif event.is_action_pressed("tomb_accept"):
		_pad_primary()
	elif event.is_action_pressed("tomb_door"):
		_use_selected_door()
	elif event.is_action_pressed("tomb_target_next"):
		_pad_next(_prop_picker, _prop_ids.size())
	elif event.is_action_pressed("tomb_door_next"):
		_pad_next(_door_picker, _door_ids.size())
		_message("Doorway: " + _door_picker.get_item_text(_door_picker.selected) if _door_picker.selected >= 0 else "No doorway.")
	elif event.is_action_pressed("tomb_view_left"):
		_turn(-ROTATION_STEP)
	elif event.is_action_pressed("tomb_view_right"):
		_turn(ROTATION_STEP)


func _unhandled_key_input(event: InputEvent) -> void:
	if not _ready_for_input or _pad_journal or _save_code.has_focus() or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_W, KEY_UP: _walk_one(Vector2i(0, -1))
		KEY_A, KEY_LEFT: _walk_one(Vector2i(-1, 0))
		KEY_S, KEY_DOWN: _walk_one(Vector2i(0, 1))
		KEY_D, KEY_RIGHT: _walk_one(Vector2i(1, 0))
		KEY_Q: _turn(-ROTATION_STEP)
		KEY_E: _turn(ROTATION_STEP)
		KEY_SPACE: _inspect_prop()
		KEY_ENTER, KEY_KP_ENTER: _use_selected_door()
		_: return
	get_viewport().set_input_as_handled()
