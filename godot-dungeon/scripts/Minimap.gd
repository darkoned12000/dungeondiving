extends Control

signal clicked

var main: Node = null
var enlarged: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit()

func _draw() -> void:
	if main == null:
		return

	var map: Array = main.map
	if map.is_empty():
		return

	var map_w: int = map[0].length()
	var map_h: int = map.size()

	var available: Vector2 = size - Vector2(8, 8)
	var ts: float = minf(available.x / map_w, available.y / map_h)
	ts = maxf(ts, 4.0)

	var origin: Vector2 = (size - Vector2(map_w, map_h) * ts) * 0.5

	if enlarged:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.05, 0.08))

	for y in range(map_h):
		var row: String = map[y]
		for x in range(row.length()):
			var r := Rect2(origin + Vector2(x, y) * ts, Vector2(ts - 1, ts - 1))
			var col := Color(0.17, 0.15, 0.19) if row[x] == "#" else Color(0.55, 0.48, 0.35)
			draw_rect(r, col)

	# Player
	var p: Vector2i = main.player_grid
	var pc: Vector2 = origin + Vector2(p.x + 0.5, p.y + 0.5) * ts
	draw_circle(pc, ts * 0.42, Color(0.15, 0.85, 0.25))
	draw_circle(pc, ts * 0.22, Color(0.05, 0.35, 0.1))

	# Facing arrow
	var f := Vector2.ZERO
	match main.facing:
		0: f = Vector2(0, -1)
		1: f = Vector2(1, 0)
		2: f = Vector2(0, 1)
		3: f = Vector2(-1, 0)
	draw_line(pc, pc + f * (ts * 0.85), Color(0.95, 1.0, 0.45), 2.0 if enlarged else 1.6)

	# Goblin marker (drawn as chunky pixels so it stays crisp at every map size).
	_draw_goblin_marker(main.monster_grid, origin, ts)


func _draw_goblin_marker(grid_pos: Vector2i, origin: Vector2, ts: float) -> void:
	if grid_pos.x < 0 or grid_pos.y < 0:
		return

	var pixels := [
		"....GGGG....",
		"...GGGGGG...",
		"..GSGGGSGG..",
		".GGGGGGGGGG.",
		".GGSGGSGGGG.",
		"..GGGGGGGG..",
		"...KKKKKK...",
		"..KKYYYYKK..",
		"..KYYYYYYK..",
		"...KYYYYK...",
		"...KKRRKK...",
		"....KKKK...."
	]
	var palette := {
		"G": Color(0.30, 0.78, 0.20),
		"S": Color(0.08, 0.34, 0.10),
		"K": Color(0.28, 0.16, 0.10),
		"Y": Color(0.88, 0.68, 0.36),
		"R": Color(0.72, 0.12, 0.12)
	}
	var pixel_size := ts * 0.88 / 12.0
	var sprite_size := pixel_size * 12.0
	var top_left := origin + Vector2(grid_pos.x + 0.5, grid_pos.y + 0.5) * ts - Vector2(sprite_size, sprite_size) * 0.5

	for y in range(pixels.size()):
		for x in range(pixels[y].length()):
			var symbol: String = pixels[y][x]
			if palette.has(symbol):
				draw_rect(
					Rect2(top_left + Vector2(x, y) * pixel_size, Vector2(pixel_size, pixel_size)),
					palette[symbol]
				)
