extends RefCounted
class_name CharacterData

# Identity
var character_name: String = "Unknown"
var age: int = 0
var race: String = "Unchosen"
var portrait_path: String = ""

# Class identity and progression
var base_class: String = ""
var current_class: String = ""
var level: int = 1
var experience: int = 0

# Core attributes
var strength: int = 10
var dexterity: int = 10
var constitution: int = 10
var wisdom: int = 10
var intelligence: int = 10
var charisma: int = 10

# Character resources
var hp: int = 10
var max_hp: int = 10
var mp: int = 0
var max_mp: int = 0


# Inventory and equipment
const INVENTORY_SIZE := 25

const EQUIPMENT_SLOTS := [
	"Head",
	"Chest",
	"Hands",
	"Legs",
	"Feet",
	"Main Hand",
	"Off Hand",
	"Belt",
	"Accessory 1",
	"Accessory 2"
]

var inventory: Array = []
var equipment: Dictionary = {}


func _init() -> void:
	# Create 25 empty inventory slots.
	inventory.resize(INVENTORY_SIZE)

	# Create all equipment slots.
	for slot in EQUIPMENT_SLOTS:
		equipment[slot] = null


# Place an item in the first empty inventory slot. Returns false if the inventory is full.
func add_to_inventory(item: ItemData) -> bool:
	var index := inventory.find(null)
	if index == -1:
		return false
	inventory[index] = item
	return true


# Return the six core attributes as a dictionary.
func get_attributes() -> Dictionary:
	return {
		"STR": strength,
		"DEX": dexterity,
		"CON": constitution,
		"WIS": wisdom,
		"INT": intelligence,
		"CHA": charisma
	}


# D&D-style ability modifier.
func get_attribute_modifier(attribute: int) -> int:
	return floori(float(attribute - 10) / 2.0)


# Dexterity modifier used for initiative.
func get_initiative_modifier() -> int:
	return get_attribute_modifier(dexterity)


# Roll initiative using a d20 and the Dexterity modifier.
func roll_initiative() -> int:
	return randi_range(1, 20) + get_initiative_modifier()
