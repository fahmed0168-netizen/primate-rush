extends Node
# Central cosmetic database and equip state. Every item here is a real mesh built
# by CosmeticModels; nothing in the UI points at an item that does not exist.

signal cosmetics_changed

const CosmeticModelsScript := preload("res://scripts/cosmetics/cosmetic_models.gd")

const CATEGORIES := ["hat", "glasses", "head", "extra"]
const CATEGORY_NAMES := {"hat": "Hats", "glasses": "Glasses", "head": "Head", "extra": "Extras"}

var catalog := {
	"hat": [
		{"id": "hat_cap", "name": "Field Cap"},
		{"id": "hat_top", "name": "Tall Hat"},
		{"id": "hat_crown", "name": "Spike Crown"},
	],
	"glasses": [
		{"id": "glasses_round", "name": "Round Specs"},
		{"id": "glasses_square", "name": "Block Shades"},
		{"id": "glasses_visor", "name": "Visor"},
	],
	"head": [
		{"id": "head_band", "name": "Sweatband"},
		{"id": "head_halo", "name": "Glow Ring"},
	],
	"extra": [
		{"id": "extra_ears", "name": "Round Ears"},
		{"id": "extra_leaves", "name": "Leaf Crown"},
	],
}

var equipped := {"hat": "", "glasses": "", "head": "", "extra": ""}

func _ready() -> void:
	load_equipped()

func load_equipped() -> void:
	var saved: Dictionary = SaveManager.get_cosmetics()
	for c in CATEGORIES:
		equipped[c] = String(saved.get(c, ""))

func get_equipped() -> Dictionary:
	return equipped.duplicate()

func items_in(category: String) -> Array:
	return catalog.get(category, [])

func item_name(id: String) -> String:
	for c in CATEGORIES:
		for item in catalog[c]:
			if item["id"] == id:
				return item["name"]
	return ""

func equip(category: String, id: String) -> void:
	if not CATEGORIES.has(category):
		return
	equipped[category] = id
	_persist()
	emit_signal("cosmetics_changed")

func unequip(category: String) -> void:
	equip(category, "")

func toggle(category: String, id: String) -> void:
	if equipped.get(category, "") == id:
		unequip(category)
	else:
		equip(category, id)

func _persist() -> void:
	SaveManager.set_cosmetics(equipped.duplicate())

# Attaches the equipped items to a character anchor (head or arms node).
func apply_to_character(anchor: Spatial, equip_data: Dictionary) -> void:
	if anchor == null:
		return
	for child in anchor.get_children():
		if child.has_meta("cosmetic"):
			child.queue_free()
	for c in CATEGORIES:
		var id := String(equip_data.get(c, ""))
		if id == "":
			continue
		var color: Color = Constants.COLORS[clamp(Constants.player_color, 0, Constants.COLORS.size() - 1)]
		var holder := Spatial.new()
		holder.set_meta("cosmetic", true)
		holder.name = "Cosmetic_" + id
		anchor.add_child(holder)
		for mesh in CosmeticModelsScript.build(id, color):
			holder.add_child(mesh)
