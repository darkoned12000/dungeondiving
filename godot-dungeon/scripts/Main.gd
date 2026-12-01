extends Node3D

## First-person grid dungeon crawler demo (Wizardry / Bard's Tale / EotB feel).
## W/S or Up/Down = step forward/back, A/D = strafe, Q/E or Left/Right = turn 90 degrees.

const TILE := 2.0
const WALL_HEIGHT := 2.5
const EYE_HEIGHT := 1.2
const MOVE_TIME := 0.18
const TURN_TIME := 0.15

var map: Array[String] = [
	"##########",
	"#........#",
	"#.##.....#",
	"#.#......#",
	"#.##..#..#",
	"#.....#..#",
	"##########",
]

var player_grid := Vector2i(1, 1)
var monster_grid := Vector2i(-1, -1)
var facing := 1 # 0=N(-Z) 1=E(+X) 2=S(+Z) 3=W(-X)
var yaw_steps := 0 # unbounded turn counter so the tween never takes the "long way round"
var busy := false

var player: Node3D
var camera: Camera3D

func _ready() -> void:
	_build_environment()
	_build_dungeon()
	_build_player()
	_spawn_monster(Vector2i(5, 3))
	_build_hud()

func _build_hud() -> void:
	var hud := preload("res://scripts/HUD.gd").new()
	hud.main = self
	add_child(hud)

# ---------- movement ----------

func _unhandled_input(event: InputEvent) -> void:
	if busy or not (event is InputEventKey) or not event.pressed:
		return
	match event.keycode:
		KEY_Q, KEY_LEFT: _turn(-1)
		KEY_E, KEY_RIGHT: _turn(1)
		KEY_W, KEY_UP: _step(_forward())
		KEY_S, KEY_DOWN: _step(-_forward())
		KEY_A: _step(_left())
		KEY_D: _step(-_left())

func _process(_delta: float) -> void:
	# Allow holding a key to keep walking.
	if busy:
		return
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		_step(_forward())
	elif Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		_step(-_forward())

func _turn(dir: int) -> void:
	busy = true
	facing = (facing + dir + 4) % 4
	yaw_steps += dir
	# Godot yaw is counter-clockwise from above, so a right turn is NEGATIVE yaw.
	var tw := create_tween()
	tw.tween_property(player, "rotation:y", -yaw_steps * PI / 2.0, TURN_TIME)
	tw.finished.connect(func(): busy = false)

func _step(dir: Vector2i) -> void:
	var new_pos := player_grid + dir
	if not _is_walkable(new_pos):
		return
	busy = true
	player_grid = new_pos
	var tw := create_tween()
	tw.tween_property(player, "position", _grid_to_world(player_grid), MOVE_TIME)
	tw.finished.connect(func(): busy = false)

func _forward() -> Vector2i:
	match facing:
		0: return Vector2i(0, -1)
		1: return Vector2i(1, 0)
		2: return Vector2i(0, 1)
		_: return Vector2i(-1, 0)

func _left() -> Vector2i:
	var f := _forward()
	return Vector2i(f.y, -f.x)

func _is_walkable(g: Vector2i) -> bool:
	if g.y < 0 or g.y >= map.size():
		return false
	var row: String = map[g.y]
	if g.x < 0 or g.x >= row.length():
		return false
	return row[g.x] != "#"

func _grid_to_world(g: Vector2i) -> Vector3:
	return Vector3(g.x * TILE, 0.0, g.y * TILE)

# ---------- building the world ----------

func _build_player() -> void:
	player = Node3D.new()
	player.name = "Player"
	add_child(player)
	camera = Camera3D.new()
	camera.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	camera.fov = 65.0
	camera.current = true
	player.add_child(camera)
	# Torch: a light that travels with the party, so walls get darker with distance.
	var torch := OmniLight3D.new()
	torch.position = Vector3(0.0, EYE_HEIGHT + 0.3, 0.0)
	torch.light_color = Color(1.0, 0.78, 0.5)
	torch.light_energy = 2.2
	torch.omni_range = 9.0
	torch.omni_attenuation = 1.4
	player.add_child(torch)
	player.position = _grid_to_world(player_grid)
	yaw_steps = facing
	player.rotation.y = -yaw_steps * PI / 2.0

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.25, 0.35)
	env.ambient_light_energy = 0.35
	env.fog_enabled = true
	env.fog_light_color = Color(0.0, 0.0, 0.0)
	env.fog_density = 0.07
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _make_texture(base: Color, line: Color, rows: int) -> ImageTexture:
	# Procedural brick/tile pattern so surfaces have visible detail (no external assets).
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(base)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var bh := size / rows
	for r in range(rows):
		var y0 := r * bh
		var offset := (size / 4) if r % 2 == 1 else 0
		for x in range(size):
			for y in range(y0, y0 + bh):
				var on_line := (y == y0) or ((x + offset) % (size / 2) == 0)
				if on_line:
					img.set_pixel(x, y, line)
				else:
					var n := rng.randf_range(-0.04, 0.04)
					img.set_pixel(x, y, Color(base.r + n, base.g + n, base.b + n))
	var tex := ImageTexture.create_from_image(img)
	return tex

func _material(tex: Texture2D, uv_scale: Vector3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.uv1_scale = uv_scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 1.0
	return m

func _build_dungeon() -> void:
	var wall_mat := _material(_make_texture(Color(0.45, 0.42, 0.40), Color(0.15, 0.14, 0.13), 4), Vector3(1, 1, 1))
	var w := map[0].length()
	var h := map.size()

	for y in range(h):
		var row: String = map[y]
		for x in range(row.length()):
			if row[x] == "#":
				var wall := MeshInstance3D.new()
				var box := BoxMesh.new()
				box.size = Vector3(TILE, WALL_HEIGHT, TILE)
				wall.mesh = box
				wall.position = Vector3(x * TILE, WALL_HEIGHT / 2.0, y * TILE)
				wall.material_override = wall_mat
				add_child(wall)

	var center := Vector3((w - 1) * TILE / 2.0, 0.0, (h - 1) * TILE / 2.0)
	var span := Vector2(w * TILE, h * TILE)

	var floor_mi := MeshInstance3D.new()
	var floor_plane := PlaneMesh.new()
	floor_plane.size = span
	floor_mi.mesh = floor_plane
	floor_mi.position = center
	floor_mi.material_override = _material(_make_texture(Color(0.30, 0.28, 0.26), Color(0.12, 0.11, 0.10), 2), Vector3(w, h, 1))
	add_child(floor_mi)

	var ceil_mi := MeshInstance3D.new()
	var ceil_plane := PlaneMesh.new()
	ceil_plane.size = span
	ceil_plane.flip_faces = true # plane faces up by default; flip so it faces down at the player
	ceil_mi.mesh = ceil_plane
	ceil_mi.position = center + Vector3(0.0, WALL_HEIGHT, 0.0)
	ceil_mi.material_override = _material(_make_texture(Color(0.22, 0.20, 0.19), Color(0.10, 0.09, 0.09), 2), Vector3(w, h, 1))
	add_child(ceil_mi)

func _spawn_monster(g: Vector2i) -> void:
	monster_grid = g

	var m := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(TILE * 0.8, WALL_HEIGHT * 0.8)
	m.mesh = quad
	m.position = Vector3(g.x * TILE, quad.size.y / 2.0, g.y * TILE)

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _make_goblin_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	add_child(m)


func _make_goblin_texture() -> ImageTexture:
	# Small transparent pixel-art sprite, enlarged with nearest-neighbour filtering.
	var pixels := [
		"................",
		".....GGGGGG.....",
		"...GGGGGGGGGG...",
		"..GSGGGGGGSGG...",
		".GGGGGGGGGGGGG..",
		".GGSGGGGGGSGGG..",
		"..GGGGGGGGGGG...",
		"...GGKKKKGG.....",
		"..KKKKKKKKKK....",
		".KKKYYYYYYKKK...",
		".KKYYYYYYYYKK...",
		"..KYYYYYYYYK....",
		"...KYYRRYYK.....",
		"...KKKKKKKK.....",
		"..KK......KK....",
		"................"
	]
	var palette := {
		"G": Color(0.30, 0.78, 0.20, 1.0),
		"S": Color(0.08, 0.34, 0.10, 1.0),
		"K": Color(0.25, 0.14, 0.09, 1.0),
		"Y": Color(0.88, 0.68, 0.36, 1.0),
		"R": Color(0.72, 0.12, 0.12, 1.0)
	}
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y in range(pixels.size()):
		for x in range(pixels[y].length()):
			var symbol: String = pixels[y][x]
			if palette.has(symbol):
				img.set_pixel(x, y, palette[symbol])
	return ImageTexture.create_from_image(img)
