extends Spatial
class_name CosmeticItem
# A single cosmetic model, used for menu previews and for anything that needs to
# show an item on its own.

export var item_id := "hat_cap"
export var item_color := Color(0.35, 0.62, 0.95)

func _ready() -> void:
	rebuild()

func set_item(id: String, color: Color) -> void:
	item_id = id
	item_color = color
	rebuild()

func rebuild() -> void:
	for child in get_children():
		child.queue_free()
	for mesh in CosmeticModels.build(item_id, item_color):
		add_child(mesh)
