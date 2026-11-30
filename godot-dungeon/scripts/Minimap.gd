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

	# Example red marker
	draw_circle(origin + Vector2(5.5, 3.5) * ts, ts * 0.32, Color(0.95, 0.2, 0.2))
