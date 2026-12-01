extends CanvasLayer

var main: Node = null

var _compass_needle: Control
var _compass_label: Label
var _minimap: Control
var _party: VBoxContainer
var party_members: Array[CharacterData] = []
var selected_character: CharacterData = null
var _party_cards: Array[PanelContainer] = []
var _log: RichTextLabel
var _info_label: Label
var _popup: PanelContainer
var _big_minimap: Control
var _popup_backdrop: ColorRect
var _popup_center: CenterContainer

# CHARACTER INFORMATION SCREEN
var _character_backdrop: ColorRect
var _character_center: CenterContainer
var _character_panel: PanelContainer
var _character_portrait: TextureRect
var _character_identity: Label
var _character_resources: Label
var _character_name: Label
var _attribute_labels: Dictionary = {}

var _inventory_grid: GridContainer
var _inventory_buttons: Array[ItemSlot] = []

var _equipment_buttons: Dictionary = {}
var _item_info_name: Label
var _item_info_slot: Label
var _item_info_description: Label
var _item_info_details: Label


@export var portrait_paths: Array[String] = [
	"res://portraits/mage.png",
	"res://portraits/warrior.png",
	"res://portraits/rogue.png",
	"res://portraits/cleric.png"
]

const GOLD := Color(0.82, 0.65, 0.28)
const TEXT_GOLD := Color(0.95, 0.85, 0.58)
const PANEL := Color(0.055, 0.05, 0.075, 0.94)
const MUTED := Color(0.72, 0.68, 0.57)


func _ready() -> void:
	layer = 10
	_build_ui()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# LEFT COLUMN: compass, minimap, and vertically stacked party cards.
	var left_frame := _make_panel()
	left_frame.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left_frame.offset_left = 12
	left_frame.offset_top = 12
	left_frame.offset_right = 224
	left_frame.offset_bottom = -108
	root.add_child(left_frame)

	var left_column := VBoxContainer.new()
	left_column.add_theme_constant_override("separation", 9)
	left_frame.add_child(left_column)

	var navigation := HBoxContainer.new()
	navigation.alignment = BoxContainer.ALIGNMENT_CENTER
	navigation.add_theme_constant_override("separation", 8)
	left_column.add_child(navigation)
	navigation.add_child(_build_compass())

	var minimap_script = preload("res://scripts/Minimap.gd")
	_minimap = minimap_script.new()
	_minimap.custom_minimum_size = Vector2(112, 112)
	_minimap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_minimap.clicked.connect(_on_minimap_clicked)
	left_column.add_child(_minimap)

	left_column.add_child(_make_section_label("THE PARTY"))
	_party = VBoxContainer.new()
	_party.add_theme_constant_override("separation", 6)
	left_column.add_child(_party)

	_create_initial_party()

	# RIGHT COLUMN: current location/status and a tall scrolling event log.
	var right_frame := _make_panel()
	right_frame.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	right_frame.offset_left = -304
	right_frame.offset_top = 12
	right_frame.offset_right = -12
	right_frame.offset_bottom = -108
	root.add_child(right_frame)

	var right_column := VBoxContainer.new()
	right_column.add_theme_constant_override("separation", 8)
	right_frame.add_child(right_column)
	right_column.add_child(_make_section_label("ADVENTURE LOG"))

	_info_label = Label.new()
	_info_label.text = "You stand in a dark corridor."
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_label.add_theme_font_size_override("font_size", 13)
	_info_label.add_theme_color_override("font_color", TEXT_GOLD)
	right_column.add_child(_info_label)

	var log_frame := PanelContainer.new()
	log_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var log_style := StyleBoxFlat.new()
	log_style.bg_color = Color(0.025, 0.025, 0.04, 0.82)
	log_style.border_color = Color(0.28, 0.25, 0.21)
	log_style.set_border_width_all(1)
	log_style.content_margin_left = 8
	log_style.content_margin_right = 8
	log_style.content_margin_top = 8
	log_style.content_margin_bottom = 8
	log_frame.add_theme_stylebox_override("panel", log_style)
	right_column.add_child(log_frame)

	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.fit_content = false
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.add_theme_color_override("default_color", MUTED)
	_log.add_theme_font_size_override("normal_font_size", 13)
	log_frame.add_child(_log)

	log_msg("You enter the dungeon.")
	log_msg("The air is cold and still.")

	# BOTTOM COMMAND STRIP: keyboard remains the movement interface.
	var action_frame := _make_panel()
	action_frame.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	action_frame.offset_left = 236
	action_frame.offset_top = -94
	action_frame.offset_right = -316
	action_frame.offset_bottom = -10
	root.add_child(action_frame)

	var action_row := HBoxContainer.new()
	action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	action_row.add_theme_constant_override("separation", 12)
	action_frame.add_child(action_row)

	var exploration_label := Label.new()
	exploration_label.text = "EXPLORATION"
	exploration_label.add_theme_font_size_override("font_size", 12)
	exploration_label.add_theme_color_override("font_color", TEXT_GOLD)
	action_row.add_child(exploration_label)

	_add_key_hint(action_row, "W / S", "MOVE")
	_add_key_hint(action_row, "A / D", "STRAFE")
	_add_key_hint(action_row, "Q / E", "TURN")
	_add_key_hint(action_row, "MAP", "CLICK TO EXPAND")

	# ENLARGED MAP POPUP.
	_popup_backdrop = ColorRect.new()
	_popup_backdrop.color = Color(0.0, 0.0, 0.0, 0.62)
	_popup_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_popup_backdrop.visible = false
	_popup_backdrop.gui_input.connect(_on_popup_backdrop_input)
	root.add_child(_popup_backdrop)

	_popup_center = CenterContainer.new()
	_popup_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup_center.mouse_filter = Control.MOUSE_FILTER_PASS
	_popup_center.visible = false
	root.add_child(_popup_center)

	_popup = PanelContainer.new()
	_popup.custom_minimum_size = Vector2(480, 480)
	_popup.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_popup.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var popup_style := StyleBoxFlat.new()
	popup_style.bg_color = Color(0.05, 0.04, 0.07, 0.98)
	popup_style.border_color = GOLD
	popup_style.set_border_width_all(3)
	popup_style.set_corner_radius_all(8)
	popup_style.shadow_color = Color(0, 0, 0, 0.6)
	popup_style.shadow_size = 10
	_popup.add_theme_stylebox_override("panel", popup_style)
	_popup_center.add_child(_popup)

	var popup_column := VBoxContainer.new()
	popup_column.add_theme_constant_override("separation", 4)
	_popup.add_child(popup_column)

	var popup_title := Label.new()
	popup_title.text = "DUNGEON MAP"
	popup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_title.add_theme_font_size_override("font_size", 18)
	popup_title.add_theme_color_override("font_color", TEXT_GOLD)
	popup_column.add_child(popup_title)

	var big_script = preload("res://scripts/Minimap.gd")
	_big_minimap = big_script.new()
	_big_minimap.enlarged = true
	_big_minimap.custom_minimum_size = Vector2(440, 420)
	_big_minimap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_big_minimap.clicked.connect(_close_popup)
	popup_column.add_child(_big_minimap)

	var popup_hint := Label.new()
	popup_hint.text = "Click map or press ESC to close"
	popup_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_hint.add_theme_font_size_override("font_size", 12)
	popup_hint.add_theme_color_override("font_color", MUTED)
	popup_column.add_child(popup_hint)

	_build_character_screen(root)


func _build_character_screen(root: Control) -> void:
	# Dark background behind the character screen.
	_character_backdrop = ColorRect.new()
	_character_backdrop.color = Color(0.0, 0.0, 0.0, 0.72)
	_character_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_character_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_character_backdrop.visible = false
	root.add_child(_character_backdrop)

	# Center the character panel.
	_character_center = CenterContainer.new()
	_character_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_character_center.mouse_filter = Control.MOUSE_FILTER_PASS
	_character_center.visible = false
	root.add_child(_character_center)

	# Main character panel.
	_character_panel = PanelContainer.new()
	_character_panel.custom_minimum_size = Vector2(1100, 650)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.045, 0.075, 0.99)
	panel_style.border_color = GOLD
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 16
	panel_style.content_margin_right = 16
	panel_style.content_margin_top = 14
	panel_style.content_margin_bottom = 14

	_character_panel.add_theme_stylebox_override("panel", panel_style)
	_character_center.add_child(_character_panel)

	var main_column := VBoxContainer.new()
	main_column.add_theme_constant_override("separation", 12)
	_character_panel.add_child(main_column)

	# Screen title.
	var title := Label.new()
	title.text = "CHARACTER INFORMATION"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", TEXT_GOLD)
	main_column.add_child(title)

	var separator := HSeparator.new()
	main_column.add_child(separator)

	# Main content area.
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 20)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_column.add_child(content)

	# LEFT SIDE: name, portrait flanked by equipment slots, and attributes.
	var left_column := VBoxContainer.new()
	left_column.custom_minimum_size = Vector2(420, 0)
	left_column.add_theme_constant_override("separation", 12)
	content.add_child(left_column)

	_character_name = Label.new()
	_character_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_character_name.add_theme_font_size_override("font_size", 18)
	_character_name.add_theme_color_override("font_color", TEXT_GOLD)
	left_column.add_child(_character_name)

	var paper_doll := HBoxContainer.new()
	paper_doll.alignment = BoxContainer.ALIGNMENT_CENTER
	paper_doll.add_theme_constant_override("separation", 12)
	left_column.add_child(paper_doll)

	paper_doll.add_child(_make_equipment_column(0))

	_character_portrait = TextureRect.new()
	_character_portrait.custom_minimum_size = Vector2(180, 180)
	_character_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_character_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_character_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_character_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	paper_doll.add_child(_character_portrait)

	paper_doll.add_child(_make_equipment_column(1))

	var attributes_title := Label.new()
	attributes_title.text = "ATTRIBUTES"
	attributes_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	attributes_title.add_theme_font_size_override("font_size", 16)
	attributes_title.add_theme_color_override("font_color", TEXT_GOLD)
	left_column.add_child(attributes_title)

	var attributes_grid := GridContainer.new()
	attributes_grid.columns = 3
	attributes_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	attributes_grid.add_theme_constant_override("h_separation", 28)
	attributes_grid.add_theme_constant_override("v_separation", 6)
	left_column.add_child(attributes_grid)

	for attribute in ["STR", "DEX", "CON", "WIS", "INT", "CHA"]:
		var attribute_label := Label.new()
		attribute_label.add_theme_font_size_override("font_size", 15)
		attribute_label.add_theme_color_override("font_color", MUTED)
		attributes_grid.add_child(attribute_label)
		_attribute_labels[attribute] = attribute_label

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_column.add_child(spacer)

	# Level up needs a stat point system, so it stays disabled for now.
	var level_up_button := Button.new()
	level_up_button.text = "LEVEL UP"
	level_up_button.disabled = true
	level_up_button.custom_minimum_size = Vector2(0, 40)
	left_column.add_child(level_up_button)

	# INVENTORY SECTION.
	var inventory_column := VBoxContainer.new()
	inventory_column.custom_minimum_size = Vector2(300, 0)
	inventory_column.add_theme_constant_override("separation", 8)
	content.add_child(inventory_column)

	var inventory_title := Label.new()
	inventory_title.text = "INVENTORY"
	inventory_title.add_theme_font_size_override("font_size", 16)
	inventory_title.add_theme_color_override("font_color", TEXT_GOLD)
	inventory_column.add_child(inventory_title)

	_inventory_grid = GridContainer.new()
	_inventory_grid.columns = 5
	_inventory_grid.add_theme_constant_override("h_separation", 5)
	_inventory_grid.add_theme_constant_override("v_separation", 5)
	inventory_column.add_child(_inventory_grid)

	_inventory_buttons.clear()

	for i in range(CharacterData.INVENTORY_SIZE):
		var slot_button := ItemSlot.new("inventory", i)
		slot_button.text = "—"
		slot_button.custom_minimum_size = Vector2(52, 52)
		slot_button.add_theme_font_size_override("font_size", 10)
		slot_button.item_dropped.connect(_on_item_dropped)
		slot_button.pressed.connect(_on_item_slot_pressed.bind(slot_button))
		_inventory_grid.add_child(slot_button)
		_inventory_buttons.append(slot_button)

	# Item details for the clicked inventory or equipment slot.
	var info_panel := _make_panel()
	info_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inventory_column.add_child(info_panel)

	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 6)
	info_panel.add_child(info_box)

	_item_info_name = Label.new()
	_item_info_name.add_theme_font_size_override("font_size", 14)
	_item_info_name.add_theme_color_override("font_color", TEXT_GOLD)
	info_box.add_child(_item_info_name)

	_item_info_slot = Label.new()
	_item_info_slot.add_theme_font_size_override("font_size", 12)
	_item_info_slot.add_theme_color_override("font_color", MUTED)
	info_box.add_child(_item_info_slot)

	_item_info_description = Label.new()
	_item_info_description.add_theme_font_size_override("font_size", 13)
	_item_info_description.add_theme_color_override("font_color", MUTED)
	_item_info_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_box.add_child(_item_info_description)

	_item_info_details = Label.new()
	_item_info_details.add_theme_font_size_override("font_size", 13)
	_item_info_details.add_theme_color_override("font_color", TEXT_GOLD)
	_item_info_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_box.add_child(_item_info_details)

	_show_item_info(null)

	# RIGHT SIDE: character information.
	var info_column := VBoxContainer.new()
	info_column.custom_minimum_size = Vector2(260, 0)
	info_column.add_theme_constant_override("separation", 8)
	content.add_child(info_column)

	var info_title := Label.new()
	info_title.text = "INFORMATION"
	info_title.add_theme_font_size_override("font_size", 16)
	info_title.add_theme_color_override("font_color", TEXT_GOLD)
	info_column.add_child(info_title)

	_character_identity = Label.new()
	_character_identity.add_theme_font_size_override("font_size", 14)
	_character_identity.add_theme_color_override("font_color", TEXT_GOLD)
	_character_identity.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_column.add_child(_character_identity)

	_character_resources = Label.new()
	_character_resources.add_theme_font_size_override("font_size", 13)
	_character_resources.add_theme_color_override("font_color", MUTED)
	info_column.add_child(_character_resources)

	# Bottom hint.
	var hint := Label.new()
	hint.text = "Press I or ESC to close"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", MUTED)
	main_column.add_child(hint)


func _refresh_character_screen() -> void:
	if selected_character == null:
		return

	var character := selected_character

	# Portrait.
	_character_portrait.texture = null

	if not character.portrait_path.is_empty():
		if ResourceLoader.exists(character.portrait_path):
			_character_portrait.texture = load(character.portrait_path) as Texture2D

	_character_name.text = character.character_name

	# Identity.
	_character_identity.text = (
		"Age: %d\nRace: %s\nBase Class: %s\nCurrent Class: %s\nLevel: %d"
		% [
			character.age,
			character.race,
			character.base_class,
			character.current_class,
			character.level
		]
	)

	# Health and magic.
	_character_resources.text = (
		"HP: %d / %d\nMP: %d / %d\nExperience: %d"
		% [
			character.hp,
			character.max_hp,
			character.mp,
			character.max_mp,
			character.experience
		]
	)

	var attributes := character.get_attributes()

	for attribute in ["STR", "DEX", "CON", "WIS", "INT", "CHA"]:
		_attribute_labels[attribute].text = "%s  %d" % [attribute, attributes[attribute]]

	for i in range(_inventory_buttons.size()):
		var item: ItemData = character.inventory[i]
		var slot_button := _inventory_buttons[i]
		slot_button.item = item
		slot_button.text = item.short_name if item else "—"
		slot_button.tooltip_text = item.item_name if item else ""

	for slot in _equipment_buttons:
		var item: ItemData = character.equipment[slot]
		var slot_button: ItemSlot = _equipment_buttons[slot]
		slot_button.item = item
		slot_button.text = slot + "\n" + (item.short_name if item else "—")
		slot_button.tooltip_text = item.item_name if item else ""


func _make_equipment_column(start_index: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 8)

	for i in range(start_index, CharacterData.EQUIPMENT_SLOTS.size(), 2):
		var slot: String = CharacterData.EQUIPMENT_SLOTS[i]
		var slot_button := ItemSlot.new("equipment", slot)
		slot_button.text = slot + "\n—"
		slot_button.custom_minimum_size = Vector2(100, 56)
		slot_button.add_theme_font_size_override("font_size", 12)
		slot_button.item_dropped.connect(_on_item_dropped)
		slot_button.pressed.connect(_on_item_slot_pressed.bind(slot_button))
		column.add_child(slot_button)
		_equipment_buttons[slot] = slot_button

	return column


func _make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_section_label(caption: String) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", TEXT_GOLD)
	return label


func _build_compass() -> Control:
	var compass_size := 70.0
	var compass_base := Control.new()
	compass_base.custom_minimum_size = Vector2(compass_size, compass_size)

	var ring := Panel.new()
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	var ring_style := StyleBoxFlat.new()
	ring_style.bg_color = Color(0.08, 0.07, 0.1)
	ring_style.border_color = GOLD
	ring_style.set_border_width_all(3)
	ring_style.set_corner_radius_all(999)
	ring.add_theme_stylebox_override("panel", ring_style)
	compass_base.add_child(ring)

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

	_compass_label = Label.new()
	_compass_label.text = "N"
	_compass_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_compass_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_compass_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_compass_label.add_theme_font_size_override("font_size", 24)
	_compass_label.add_theme_color_override("font_color", TEXT_GOLD)
	compass_base.add_child(_compass_label)

	_compass_needle = Control.new()
	_compass_needle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_compass_needle.pivot_offset = Vector2(compass_size / 2.0, compass_size / 2.0)
	compass_base.add_child(_compass_needle)

	var needle_drawer := Control.new()
	needle_drawer.set_anchors_preset(Control.PRESET_FULL_RECT)
	needle_drawer.draw.connect(func():
		var center := Vector2(compass_size / 2.0, compass_size / 2.0)
		var points := PackedVector2Array([
			center + Vector2(0, -22),
			center + Vector2(-6, 8),
			center + Vector2(6, 8)
		])
		needle_drawer.draw_colored_polygon(points, Color(0.9, 0.25, 0.2))
		var points2 := PackedVector2Array([
			center + Vector2(0, 18),
			center + Vector2(-4, 4),
			center + Vector2(4, 4)
		])
		needle_drawer.draw_colored_polygon(points2, Color(0.7, 0.7, 0.75))
	)
	_compass_needle.add_child(needle_drawer)
	return compass_base


func _add_key_hint(parent: HBoxContainer, key_text: String, action_text: String) -> void:
	var hint := HBoxContainer.new()
	hint.add_theme_constant_override("separation", 5)
	parent.add_child(hint)

	var key_panel := PanelContainer.new()
	var key_style := StyleBoxFlat.new()
	key_style.bg_color = Color(0.16, 0.14, 0.17)
	key_style.border_color = Color(0.48, 0.39, 0.25)
	key_style.set_border_width_all(1)
	key_style.set_corner_radius_all(3)
	key_style.content_margin_left = 5
	key_style.content_margin_right = 5
	key_style.content_margin_top = 5
	key_style.content_margin_bottom = 5
	key_panel.add_theme_stylebox_override("panel", key_style)
	hint.add_child(key_panel)

	var key_label := Label.new()
	key_label.text = key_text
	key_label.add_theme_font_size_override("font_size", 11)
	key_label.add_theme_color_override("font_color", TEXT_GOLD)
	key_panel.add_child(key_label)

	var action_label := Label.new()
	action_label.text = action_text
	action_label.add_theme_font_size_override("font_size", 10)
	action_label.add_theme_color_override("font_color", MUTED)
	hint.add_child(action_label)


func _create_initial_party() -> void:
	var mage := CharacterData.new()
	mage.character_name = "Mage"
	mage.age = 28
	mage.race = "Human"
	mage.base_class = "Mage"
	mage.current_class = "Mage"
	mage.portrait_path = portrait_paths[0]
	mage.strength = 8
	mage.dexterity = 12
	mage.constitution = 10
	mage.wisdom = 14
	mage.intelligence = 17
	mage.charisma = 11
	mage.hp = 18
	mage.max_hp = 24
	mage.mp = 20
	mage.max_mp = 20

	var warrior := CharacterData.new()
	warrior.character_name = "Warrior"
	warrior.age = 32
	warrior.race = "Human"
	warrior.base_class = "Warrior"
	warrior.current_class = "Warrior"
	warrior.portrait_path = portrait_paths[1]
	warrior.strength = 17
	warrior.dexterity = 10
	warrior.constitution = 16
	warrior.wisdom = 10
	warrior.intelligence = 8
	warrior.charisma = 11
	warrior.hp = 32
	warrior.max_hp = 40

	var rogue := CharacterData.new()
	rogue.character_name = "Rogue"
	rogue.age = 25
	rogue.race = "Human"
	rogue.base_class = "Thief"
	rogue.current_class = "Thief"
	rogue.portrait_path = portrait_paths[2]
	rogue.strength = 11
	rogue.dexterity = 17
	rogue.constitution = 12
	rogue.wisdom = 12
	rogue.intelligence = 13
	rogue.charisma = 14
	rogue.hp = 22
	rogue.max_hp = 28

	var cleric := CharacterData.new()
	cleric.character_name = "Cleric"
	cleric.age = 30
	cleric.race = "Human"
	cleric.base_class = "Cleric"
	cleric.current_class = "Cleric"
	cleric.portrait_path = portrait_paths[3]
	cleric.strength = 12
	cleric.dexterity = 10
	cleric.constitution = 13
	cleric.wisdom = 17
	cleric.intelligence = 12
	cleric.charisma = 14
	cleric.hp = 26
	cleric.max_hp = 30
	cleric.mp = 18
	cleric.max_mp = 18

	party_members = [mage, warrior, rogue, cleric]

	for item_id in ["iron_helm", "chainmail_hauberk", "leather_gloves", "greaves", "leather_boots", "longsword", "kite_shield", "leather_belt", "ring_of_vigor", "amulet_of_wisdom"]:
		warrior.add_to_inventory(ItemDatabase.get_item(item_id))

	# Display each character in the party HUD.
	for character in party_members:
		_add_party_member(character)


func _on_item_slot_pressed(slot: ItemSlot) -> void:
	_show_item_info(slot.item)


func _show_item_info(item: ItemData) -> void:
	if item == null:
		_item_info_name.text = "Empty slot"
		_item_info_slot.text = ""
		_item_info_description.text = "Click an item to see its details."
		_item_info_details.text = ""
		return

	_item_info_name.text = item.item_name
	_item_info_slot.text = "Slot: " + item.slot if item.slot != "" else ""
	_item_info_description.text = item.description
	_item_info_details.text = _format_item_details(item)


func _format_item_details(item: ItemData) -> String:
	var lines: Array[String] = []

	for stat in item.stats:
		var value = item.stats[stat]
		var value_text := _format_number(value)
		if value is float or value is int:
			value_text = "+" + value_text
		lines.append("%s: %s" % [stat.capitalize(), value_text])

	for effect in item.effects:
		lines.append(_format_effect(effect))

	return "\n".join(lines)


func _format_effect(effect: Dictionary) -> String:
	match effect.get("type", ""):
		"restore_hp":
			return "Restores %s HP" % _format_number(effect.get("amount", 0))
		"restore_mp":
			return "Restores %s MP" % _format_number(effect.get("amount", 0))
		"learn_spell":
			return "Teaches %s" % str(effect.get("spell", ""))
		"increase_stat":
			return "Increases %s by %s" % [effect.get("stat", ""), _format_number(effect.get("amount", 0))]
	return str(effect.get("type", "effect"))


func _format_number(value: Variant) -> String:
	if value is float and value == floorf(value):
		return str(int(value))
	return str(value)


func _on_item_dropped(from_slot: ItemSlot, to_slot: ItemSlot) -> void:
	if selected_character == null:
		return

	var from_item := from_slot.item
	var to_item := to_slot.item
	_set_slot_item(from_slot, to_item)
	_set_slot_item(to_slot, from_item)
	_refresh_character_screen()


func _set_slot_item(slot: ItemSlot, item: ItemData) -> void:
	if slot.kind == "inventory":
		selected_character.inventory[slot.key] = item
	else:
		selected_character.equipment[slot.key] = item


func _add_party_member(character: CharacterData) -> void:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 94)
	card.mouse_filter = Control.MOUSE_FILTER_STOP

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.085, 0.12, 0.96)
	style.border_color = Color(0.55, 0.45, 0.25)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 5
	style.content_margin_right = 5
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	card.add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)

	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(76, 76)
	portrait.size = Vector2(76, 76)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	if not character.portrait_path.is_empty():
		if FileAccess.file_exists(character.portrait_path):
			portrait.texture = load(character.portrait_path) as Texture2D
		else:
			push_error("HUD: Portrait resource not found: " + character.portrait_path)

	row.add_child(portrait)

	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	details.add_theme_constant_override("separation", 4)
	row.add_child(details)

	var name_lbl := Label.new()
	name_lbl.text = character.character_name
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", TEXT_GOLD)
	details.add_child(name_lbl)

	var hp_lbl := Label.new()
	hp_lbl.text = "HP  %d / %d" % [character.hp, character.max_hp]
	hp_lbl.add_theme_font_size_override("font_size", 10)
	hp_lbl.add_theme_color_override("font_color", MUTED)
	details.add_child(hp_lbl)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 10)
	bar.max_value = character.max_hp
	bar.value = character.hp
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.15, 0.15, 0.18)
	bar.add_theme_stylebox_override("background", bar_bg)

	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.7, 0.15, 0.15) if character.hp < character.max_hp * 0.3 else Color(0.2, 0.55, 0.2)
	bar.add_theme_stylebox_override("fill", bar_fill)
	details.add_child(bar)

	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_party.add_child(card)

	_party_cards.append(card)
	card.gui_input.connect(_on_party_card_gui_input.bind(character, card))


func _on_party_card_gui_input(
	event: InputEvent,
	character: CharacterData,
	card: PanelContainer
) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:

			# Double-click opens the character information screen.
			if event.double_click:
				_select_character(character)
				_open_character_screen()
				return

			# Single-click selects or unselects the character.
			if selected_character == character:
				_select_character(null)
			else:
				_select_character(character)


func _select_character(character: CharacterData) -> void:
	selected_character = character

	for i in range(_party_cards.size()):
		var card := _party_cards[i]
		var style := card.get_theme_stylebox("panel").duplicate() as StyleBoxFlat

		if party_members[i] == selected_character:
			style.border_color = Color(1.0, 0.82, 0.30)
			style.set_border_width_all(3)
		else:
			style.border_color = Color(0.55, 0.45, 0.25)
			style.set_border_width_all(1)

		card.add_theme_stylebox_override("panel", style)


func _on_minimap_clicked() -> void:
	_popup_backdrop.visible = true
	_popup_center.visible = true
	if _big_minimap.main == null:
		_big_minimap.main = main
	await get_tree().process_frame
	_big_minimap.queue_redraw()


func _close_popup() -> void:
	_popup_backdrop.visible = false
	_popup_center.visible = false


func _on_popup_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_close_popup()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return

	if not event.pressed or event.echo:
		return

	# Escape closes whichever popup is open.
	if event.keycode == KEY_ESCAPE:
		if _character_center.visible:
			_close_character_screen()
			get_viewport().set_input_as_handled()
			return

		if _popup_center.visible:
			_close_popup()
			get_viewport().set_input_as_handled()
			return

	# I opens or closes character information.
	if event.keycode == KEY_I:
		if _popup_center.visible:
			return

		if _character_center.visible:
			_close_character_screen()
		elif selected_character != null:
			_open_character_screen()

		get_viewport().set_input_as_handled()


func _open_character_screen() -> void:
	if selected_character == null:
		return

	_refresh_character_screen()
	_character_backdrop.visible = true
	_character_center.visible = true


func _close_character_screen() -> void:
	_character_backdrop.visible = false
	_character_center.visible = false


func log_msg(message: String) -> void:
	if _log:
		_log.append_text(message + "\n")


func set_info(message: String) -> void:
	if _info_label:
		_info_label.text = message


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
		if _popup_center != null and _popup_center.visible:
			_big_minimap.queue_redraw()

	if is_instance_valid(_compass_label):
		var dirs := ["N", "E", "S", "W"]
		_compass_label.text = dirs[main.facing]

	if is_instance_valid(_compass_needle):
		_compass_needle.rotation_degrees = main.facing * 90.0
