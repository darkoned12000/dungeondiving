extends RefCounted
class_name ItemData

var id: String
var category: String
var item_name: String
var short_name: String
# Equipment type this item fits, such as "Head" or "Accessory".
var slot: String
var description: String
var stats: Dictionary
var effects: Array


func _init(item_id: String, item_category: String, data: Dictionary) -> void:
	id = item_id
	category = item_category
	item_name = data.get("name", item_id)
	short_name = data.get("short_name", item_name)
	slot = data.get("slot", "")
	description = data.get("description", "")
	stats = data.get("stats", {})
	effects = data.get("effects", [])


static func fits_slot(check: ItemData, slot_name: String) -> bool:
	return check.slot == slot_name or (check.slot == "Accessory" and slot_name.begins_with("Accessory"))
