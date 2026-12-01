extends RefCounted
class_name ItemDatabase

const DATA_FILES := [
	"res://data/items/head_armor.json",
	"res://data/items/chest_armor.json",
	"res://data/items/leg_armor.json",
	"res://data/items/hand_armor.json",
	"res://data/items/foot_armor.json",
	"res://data/items/belt_armor.json",
	"res://data/items/main_weapon.json",
	"res://data/items/off_hand_weapon.json",
	"res://data/items/accessories.json",
	"res://data/items/food_items.json",
	"res://data/items/potions.json",
	"res://data/items/scrolls.json",
	"res://data/items/tomes.json",
	"res://data/items/stones.json"
]

static var _items: Dictionary = {}


static func get_item(item_id: String) -> ItemData:
	_load_all()
	if not _items.has(item_id):
		push_error("ItemDatabase: unknown item id '%s'" % item_id)
		return null
	return _items[item_id]


static func _load_all() -> void:
	if not _items.is_empty():
		return
	for path in DATA_FILES:
		_load_file(path)


static func _load_file(path: String) -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("ItemDatabase: could not parse " + path)
		return

	var category: String = parsed.get("category", "")
	var items: Dictionary = parsed.get("items", {})
	for item_id in items:
		var data: Dictionary = items[item_id]
		_items[item_id] = ItemData.new(item_id, category, data)
