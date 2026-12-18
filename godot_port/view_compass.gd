extends Control
## Presentation only: heading labels and arrow read the inspection angle.
## The scene's floor grid remains north-up. No domain state is written here.

const HEADINGS: Array[String] = [
	"North", "Northeast", "East", "Southeast", "South", "Southwest", "West", "Northwest"
]
const TICK_LABELS: Array[String] = ["N", "E", "S", "W"]
const FACE: Color = Color("#203340")
const INK: Color = Color("#e4edf0")
const NEEDLE: Color = Color("#ffda87")

var _angle: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(104.0, 84.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func heading_index(degrees: float) -> int:
	return posmod(floori(fposmod(degrees, 360.0) / 45.0 + 0.5), HEADINGS.size())


static func heading(degrees: float) -> String:
	return HEADINGS[heading_index(degrees)]


func show_view(degrees: float) -> void:
	if not is_finite(degrees):
		return
	var normalized: float = fposmod(degrees, 360.0)
	if is_equal_approx(normalized, _angle):
		return
	_angle = normalized
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var font: Font = ThemeDB.fallback_font
	draw_circle(center, 28.0, FACE)
	for index: int in range(TICK_LABELS.size()):
		var axis: Vector2 = Vector2.UP.rotated(index * PI / 2.0)
		draw_line(center + axis * 23.0, center + axis * 28.0, INK, 1.5, true)
		var label: String = TICK_LABELS[index]
		var width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(font, center + axis * 35.0 + Vector2(-width * 0.5, 4.0), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)
	var aim: Vector2 = Vector2.UP.rotated(deg_to_rad(_angle))
	var tip: Vector2 = center + aim * 21.0
	draw_line(center, tip, NEEDLE, 2.5, true)
	var base: Vector2 = tip - aim * 6.0
	var edge: Vector2 = aim.orthogonal() * 4.0
	draw_colored_polygon(PackedVector2Array([tip, base + edge, base - edge]), NEEDLE)
	draw_circle(center, 2.5, INK)
