extends Button
class_name ItemSlot

signal item_dropped(from_slot: ItemSlot, to_slot: ItemSlot)

# "inventory" or "equipment". The key is the inventory index or equipment slot name.
var kind: String
var key: Variant
var item: ItemData = null


func _init(slot_kind: String, slot_key: Variant) -> void:
	kind = slot_kind
	key = slot_key


func _get_drag_data(_at_position: Vector2) -> Variant:
	if item == null:
		return null

	var preview := Label.new()
	preview.text = item.item_name
	set_drag_preview(preview)
	return {"from": self}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not data is Dictionary or not data.has("from"):
		return false

	var from: ItemSlot = data["from"]
	if from == self or (from.kind == "equipment" and kind == "equipment"):
		return false

	if kind == "equipment" and from.item != null and not ItemData.fits_slot(from.item, key):
		return false

	if from.kind == "equipment" and item != null and not ItemData.fits_slot(item, from.key):
		return false

	return true


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	item_dropped.emit(data["from"], self)
