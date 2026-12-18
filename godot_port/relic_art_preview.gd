extends Control
## Small bottom-to-top atlas viewer for source and staged export art.
## This panel neither projects the room nor answers gameplay visibility.

const ATLAS: Dictionary = {
	"amber": "relic", "jade": "companion", "seal": "seal",
	"pillar": "pillar", "treasure": "treasure", "keepsake": "keepsake"
}
const PACKAGED_ROOT: String = "res://tomb_assets"
const PACKAGED_SETTING: String = "silt_sun/packaged_atlases"
const BACK: Color = Color("#203340")
const EDGE: Color = Color("#577284")

var _root: String = ""
var _cache: Dictionary = {}
var _entry: Dictionary = {}
var _asset: String = ""
var _status: String = "empty"
var _view: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(150.0, 100.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func configure_asset_root() -> void:
	if ProjectSettings.get_setting(PACKAGED_SETTING, false) == true:
		set_asset_root(PACKAGED_ROOT)
	else:
		var source_root: String = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
		set_asset_root(source_root.path_join("assets"))


func set_asset_root(path: String) -> void:
	if _root != path:
		_root = path
		_cache.clear()
		show_prop("", "", 0.0, false)


func _load_asset(asset: String) -> Dictionary:
	var png_path: String = _root.path_join(asset + "-atlas.png")
	var meta_path: String = _root.path_join(asset + "-atlas.json")
	if _root.is_empty() or not FileAccess.file_exists(meta_path):
		return {}
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	if not raw is Dictionary or raw.get("schema") != "silt-sun.horizontal-rgba.v1" \
			or raw.get("order") != "bottom-to-top,row-major":
		return {}
	for key: String in ["tileWidth", "tileHeight", "columns", "rows", "layers"]:
		var count: Variant = raw.get(key)
		if not (count is int or count is float) or not is_finite(float(count)) \
				or count < 1 or count > 256 or float(count) != floor(float(count)):
			return {}
	for key: String in ["rise", "scale", "foreshortening"]:
		var ratio: Variant = raw.get(key)
		if not (ratio is int or ratio is float) or not is_finite(float(ratio)) or ratio <= 0.0:
			return {}
	var pivot: Variant = raw.get("pivot")
	if not pivot is Array or pivot.size() != 2:
		return {}
	var tile: Vector2 = Vector2(float(raw.tileWidth), float(raw.tileHeight))
	for axis: int in range(2):
		if not (pivot[axis] is int or pivot[axis] is float) or not is_finite(float(pivot[axis])) \
				or pivot[axis] < 0.0 or pivot[axis] > tile[axis]:
			return {}
	var dims: Vector2 = Vector2(float(raw.columns), float(raw.rows))
	if raw.layers > dims.x * dims.y or tile.x * dims.x > 4096 or tile.y * dims.y > 4096:
		return {}
	var expected_size: Vector2i = Vector2i(tile * dims)
	var texture: Texture2D = null
	if _root == PACKAGED_ROOT:
		if not ResourceLoader.exists(png_path, "Texture2D"):
			return {}
		texture = ResourceLoader.load(png_path, "Texture2D") as Texture2D
		if texture == null or Vector2i(texture.get_size()) != expected_size:
			return {}
	else:
		if not FileAccess.file_exists(png_path):
			return {}
		var image: Image = Image.new()
		if image.load(png_path) != OK or image.get_size() != expected_size:
			return {}
		if DisplayServer.get_name() != "headless":
			texture = ImageTexture.create_from_image(image)
	return {
		"texture": texture, "tile": tile, "columns": int(raw.columns),
		"layers": int(raw.layers), "pivot": Vector2(float(pivot[0]), float(pivot[1])),
		"rise": float(raw.rise) / float(raw.scale), "foreshortening": float(raw.foreshortening)
	}


func show_prop(prop: String, room: String, view: float, revealed: bool) -> void:
	var source: String = str(ATLAS.get(prop, ""))
	var status: String = "empty"
	var entry: Dictionary = {}
	var angle: float = 0.0
	if not source.is_empty():
		if not revealed:
			status = "hidden"
		else:
			if not _cache.has(source):
				_cache[source] = _load_asset(source)
			entry = _cache[source]
			status = "missing" if entry.is_empty() else "ready"
			var offset: float = 180.0 if prop == "jade" else (90.0 if prop == "keepsake" and room == "vault" else 0.0)
			angle = fposmod(view + offset, 360.0) if is_finite(view) else offset
	if source == _asset and status == _status and is_equal_approx(angle, _view):
		return
	_asset = source
	_status = status
	_entry = entry
	_view = angle
	queue_redraw()


func preview_state() -> Dictionary:
	return {"asset": _asset, "status": _status, "layers": int(_entry.get("layers", 0)), "angle": _view}


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	draw_rect(Rect2(Vector2.ZERO, size), EDGE, false, 1.0)
	var texture: Texture2D = _entry.get("texture")
	if _status != "ready" or texture == null or size.x < 16.0 or size.y < 16.0:
		return
	var tile: Vector2 = _entry.tile
	var pivot: Vector2 = _entry.pivot
	var layers: int = _entry.layers
	var columns: int = _entry.columns
	var rise: float = _entry.rise
	var squash: float = _entry.foreshortening
	var radius: float = Vector2(maxf(pivot.x, tile.x - pivot.x), maxf(pivot.y, tile.y - pivot.y)).length()
	var stack_height: float = (layers - 1) * rise
	var scale_factor: float = minf((size.x - 14.0) / (2.0 * radius),
		(size.y - 14.0) / (2.0 * radius * squash + stack_height))
	var anchor: Vector2 = size * 0.5 + Vector2(0.0, stack_height * scale_factor * 0.5)
	var rotation: Transform2D = Transform2D(deg_to_rad(_view), Vector2.ZERO)
	for layer: int in range(layers):
		var at: Vector2 = Vector2(layer % columns, floori(float(layer) / columns)) * tile
		var origin: Vector2 = anchor - Vector2(0.0, layer * rise * scale_factor)
		var projection: Transform2D = Transform2D(
			Vector2(scale_factor, 0.0), Vector2(0.0, scale_factor * squash), origin)
		draw_set_transform_matrix(projection * rotation)
		draw_texture_rect_region(texture, Rect2(-pivot, tile), Rect2(at, tile))
	draw_set_transform_matrix(Transform2D.IDENTITY)
