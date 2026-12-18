extends SceneTree
## Authored 720p bounds and prompt-state check. Does not require a physical TV.

const MAIN = preload("res://sunstone_greybox.tscn")
const DESIGN: Vector2i = Vector2i(1280, 720)
const SAFE: Rect2 = Rect2(64, 36, 1152, 648)
var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var screen: SubViewport = SubViewport.new()
	screen.size = DESIGN
	root.add_child(screen)
	var game = MAIN.instantiate()
	screen.add_child(game)
	var scroll: ScrollContainer = game.find_child("TombPlayScroll", true, false) as ScrollContainer
	var strip: PanelContainer = game.find_child("TombControllerStrip", true, false) as PanelContainer
	var status: Label = game.find_child("TombPinnedStatus", true, false) as Label
	var hint: Label = game.find_child("TombGamepadHint", true, false) as Label
	var journal: PanelContainer = game.find_child("TombPadJournal", true, false) as PanelContainer
	if not scroll or not strip or not status or not hint or not journal:
		push_error("TV scene controls are missing")
		quit(1)
		return
	await process_frame
	await process_frame
	_expect(ProjectSettings.get_setting("display/window/size/viewport_width") == DESIGN.x,
		"1280x720 project width")
	_expect(ProjectSettings.get_setting("display/window/size/viewport_height") == DESIGN.y,
		"1280x720 project height")
	var first: Rect2 = strip.get_global_rect()
	_expect(SAFE.encloses(first) and first.size.y >= 104.0, "play strip fits and occupies its own reserved area")
	_expect(not scroll.is_ancestor_of(strip) and strip.is_ancestor_of(hint)
		and strip.is_ancestor_of(status), "strip and its text sit outside gameplay scrolling")
	scroll.scroll_vertical = roundi(scroll.get_v_scroll_bar().max_value)
	await process_frame
	_expect(strip.get_global_rect() == first, "gameplay scrolling cannot move the strip")

	_press(screen, JOY_BUTTON_START)
	await process_frame
	await process_frame
	_expect(journal.is_visible_in_tree() and not scroll.is_visible_in_tree(), "journal takes over scrollable play area")
	_expect(SAFE.encloses(journal.get_global_rect()) and SAFE.encloses(strip.get_global_rect()),
		"journal and pinned controls fit within safe bounds")
	_expect(hint.text.contains("X: save"), "journal displays controller checkpoint actions")
	_expect(hint.text.contains("RB: sound off"), "sounds begin muted")
	_press(screen, JOY_BUTTON_RIGHT_SHOULDER)
	_expect(hint.text.contains("RB: sound on"), "journal RB enables sound")
	_press(screen, JOY_BUTTON_Y)
	await process_frame
	_expect(status.text.contains("Confirm resume") and hint.text.contains("A: confirm"),
		"checkpoint request and confirm/cancel stay pinned")
	_press(screen, JOY_BUTTON_RIGHT_SHOULDER)
	_expect(hint.text.contains("A: confirm") and not hint.text.contains("RB: sound"),
		"RB does not dismiss a checkpoint confirmation")
	_press(screen, JOY_BUTTON_B)
	_expect(journal.is_visible_in_tree() and hint.text.contains("X: save"), "B cancels only the request")
	_expect(hint.text.contains("RB: sound on"), "RB did not change sound during confirmation")
	_press(screen, JOY_BUTTON_RIGHT_SHOULDER)
	_expect(hint.text.contains("RB: sound off"), "journal RB can mute cues again")
	_press(screen, JOY_BUTTON_B)
	await process_frame
	await process_frame
	_expect(scroll.is_visible_in_tree() and not journal.is_visible_in_tree() and hint.text.contains("D-pad/left stick moves"),
		"B closes journal and restores exploration controls")
	print("TV layout checks: %d failures" % failures)
	quit(1 if failures else 0)


func _press(screen: SubViewport, button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		screen.push_input(event, true)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
