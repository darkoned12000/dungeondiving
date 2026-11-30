extends CanvasLayer

var main: Node = null

var _compass_needle: Control          # the rotating part
var _compass_label: Label
var _minimap: Control
var _party: HBoxContainer
var _log: RichTextLabel
var _info_label: Label

@export var portrait_paths: Array[String] = [
	"res://portraits/mage.png",
	"res://portraits/warrior.png",
	"res://portraits/rogue.png",
	"res://portraits/cleric.png"
]

var _popup: PanelContainer
var _big_minimap: Control

func _ready() -> void:
	layer = 10
	_build_ui()

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# ---------- TOP BAR ----------
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 10
	top.offset_bottom = 170
	top.offset_left = 12
	top.offset_right = -12
	top.add_theme_constant_override("separation", 16)
	root.add_child(top)

	# ===== CIRCULAR COMPASS =====
	var compass_size := 70.0
	var compass_base := Control.new()
	compass_base.custom_minimum_size = Vector2(compass_size, compass_size)
	top.add_child(compass_base)

	# Outer ring
	var ring := Panel.new()
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	var ring_style := StyleBoxFlat.new()
	ring_style.bg_color = Color(0.08, 0.07, 0.1)
	ring_style.border_color = Color(0.82, 0.65, 0.28)   # brass
	ring_style.set_border_width_all(3)
	ring_style.set_corner_radius_all(999)                 # makes it a circle
	ring.add_theme_stylebox_override("panel", ring_style)
	compass_base.add_child(ring)

	# Inner dark disc
	var inner := Panel.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 6
	inner.offset_top = 6
	inner.offset_right = -6
	inner.offset_bottom = -6
	var inner_style := StyleBoxFlat.new()
	inner_style.bg_color = Color(0.05, 0.04, 0.07)
	inner_style.set_corner_radius_all(999)
	inner.add_theme_stylebox_override("panel", inner_style)
	compass_base.add_child(inner)

	# Direction letter
	_compass_label = Label.new()
	_compass_label.text = "N"
	_compass_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_compass_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_compass_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_compass_label.add_theme_font_size_override("font_size", 26)
	_compass_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.35))
	compass_base.add_child(_compass_label)

	# Needle (simple triangle we rotate)
	_compass_needle = Control.new()
	_compass_needle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_compass_needle.pivot_offset = Vector2(compass_size / 2, compass_size / 2)
	compass_base.add_child(_compass_needle)

	# We draw the needle in _draw of a child
	var needle_drawer := Control.new()
	needle_drawer.set_anchors_preset(Control.PRESET_FULL_RECT)
	needle_drawer.draw.connect(func():
		var center = Vector2(compass_size / 2, compass_size / 2)
		# North-pointing triangle (will be rotated)
		var points = PackedVector2Array([
			center + Vector2(0, -22),
			center + Vector2(-6, 8),
			center + Vector2(6, 8)
		])
		needle_drawer.draw_colored_polygon(points, Color(0.9, 0.25, 0.2))
		# small opposite end
		var points2 = PackedVector2Array([
			center + Vector2(0, 18),
			center + Vector2(-4, 4),
			center + Vector2(4, 4)
		])
		needle_drawer.draw_colored_polygon(points2, Color(0.7, 0.7, 0.75))
	)
	_compass_needle.add_child(needle_drawer)

	# ===== SMALL MINIMAP =====
	var minimap_script = preload("res://scripts/Minimap.gd")
	_minimap = minimap_script.new()
	_minimap.custom_minimum_size = Vector2(140, 140)
	_minimap.clicked.connect(_on_minimap_clicked)
	top.add_child(_minimap)

	# ---------- BOTTOM ----------
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -210
	bottom.offset_bottom = -8
	bottom.offset_left = 12
	bottom.offset_right = -12
	bottom.add_theme_constant_override("separation", 6)
	root.add_child(bottom)

	_party = HBoxContainer.new()
	_party.add_theme_constant_override("separation", 10)
	bottom.add_child(_party)

	_add_party_member("Mage", 18, 24, 0)
	_add_party_member("Warrior", 32, 40, 1)
	_add_party_member("Rogue", 22, 28, 2)
	_add_party_member("Cleric", 26, 30, 3)

	_info_label = Label.new()
	_info_label.text = "You stand in a dark corridor."
	_info_label.add_theme_font_size_override("font_size", 16)
	_info_label.add_theme_color_override("font_color", Color(0.85, 0.8, 0.6))
	bottom.add_child(_info_label)

	var log_frame := PanelContainer.new()
	log_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var ls := StyleBoxFlat.new()
	ls.bg_color = Color(0.04, 0.04, 0.07, 0.9)
	ls.border_color = Color(0.4, 0.35, 0.25)
	ls.set_border_width_all(1)
	ls.content_margin_left = 8
	ls.content_margin_right = 8
	ls.content_margin_top = 4
	ls.content_margin_bottom = 4
	log_frame.add_theme_stylebox_override("panel", ls)
	bottom.add_child(log_frame)

	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.custom_minimum_size = Vector2(0, 70)
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.add_theme_color_override("default_color", Color(0.75, 0.72, 0.6))
	log_frame.add_child(_log)

	log_msg("You enter the dungeon.")
	log_msg("The air is cold and still.")

	# ---------- ENLARGED MAP POPUP ----------
	_popup = PanelContainer.new()
	_popup.visible = false
	_popup.set_anchors_preset(Control.PRESET_CENTER)
	_popup.custom_minimum_size = Vector2(480, 480)
	# Center it
	_popup.position = get_viewport().get_visible_rect().size / 2 - Vector2(240, 240)

	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.05, 0.04, 0.07, 0.97)
	ps.border_color = Color(0.82, 0.65, 0.28)
	ps.set_border_width_all(3)
	ps.set_corner_radius_all(8)
	ps.shadow_color = Color(0, 0, 0, 0.6)
	ps.shadow_size = 10
	_popup.add_theme_stylebox_override("panel", ps)
	root.add_child(_popup)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	_popup.add_child(vbox)

	var title := Label.new()
	title.text = "Dungeon Map"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.9, 0.8, 0.4))
	vbox.add_child(title)

	var big_script = preload("res://scripts/Minimap.gd")
	_big_minimap = big_script.new()
	_big_minimap.enlarged = true
	_big_minimap.custom_minimum_size = Vector2(440, 420)
	_big_minimap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_big_minimap.clicked.connect(_close_popup)
	vbox.add_child(_big_minimap)

	var hint := Label.new()
	hint.text = "Click map to close"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.6, 0.55, 0.4))
	vbox.add_child(hint)

func _on_minimap_clicked() -> void:
	_popup.visible = true
	if _big_minimap.main == null:
		_big_minimap.main = main
	# Force correct size before drawing
	await get_tree().process_frame
	_big_minimap.queue_redraw()

func _close_popup() -> void:
	_popup.visible = false

func _add_party_member(member_name: String, hp: int, max_hp: int, portrait_idx: int = -1) -> void:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(110, 100)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.14, 0.92)
	style.border_color = Color(0.55, 0.45, 0.25)
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	card.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	card.add_child(vbox)

	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(64, 64)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	if portrait_idx >= 0 and portrait_idx < portrait_paths.size() and ResourceLoader.exists(portrait_paths[portrait_idx]):
		portrait.texture = load(portrait_paths[portrait_idx])
	else:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.25 + portrait_idx * 0.12, 0.18, 0.35))
		portrait.texture = ImageTexture.create_from_image(img)

	vbox.add_child(portrait)

	var name_lbl := Label.new()
	name_lbl.text = member_name
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", Color(0.9, 0.85, 0.6))
	vbox.add_child(name_lbl)

	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 4)
	vbox.add_child(hp_row)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(70, 12)
	bar.max_value = max_hp
	bar.value = hp
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.15, 0.15, 0.18)
	bar.add_theme_stylebox_override("background", bar_bg)

	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.7, 0.15, 0.15) if hp < max_hp * 0.3 else Color(0.2, 0.55, 0.2)
	bar.add_theme_stylebox_override("fill", bar_fill)

	hp_row.add_child(bar)

	var hp_lbl := Label.new()
	hp_lbl.text = "%d/%d" % [hp, max_hp]
	hp_lbl.add_theme_font_size_override("font_size", 11)
	hp_lbl.add_theme_color_override("font_color", Color(0.8, 0.75, 0.55))
	hp_row.add_child(hp_lbl)

	_party.add_child(card)

func log_msg(text: String) -> void:
	if _log:
		_log.append_text(text + "\n")

func set_info(text: String) -> void:
	if _info_label:
		_info_label.text = text

func _process(_delta: float) -> void:
	if main == null:
		return

	if is_instance_valid(_minimap):
		if _minimap.main == null:
			_minimap.main = main
		_minimap.queue_redraw()

	if is_instance_valid(_big_minimap):
		if _big_minimap.main == null:
			_big_minimap.main = main
		if is_instance_valid(_popup) and _popup.visible:
			_big_minimap.queue_redraw()

	# Compass
	if is_instance_valid(_compass_label):
		var dirs := ["N", "E", "S", "W"]
		_compass_label.text = dirs[main.facing]

	if is_instance_valid(_compass_needle):
		_compass_needle.rotation_degrees = main.facing * 90.0
