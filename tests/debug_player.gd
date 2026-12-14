extends Node

func _ready() -> void:
	var world := Spatial.new()
	add_child(world)
	var floor_body := StaticBody.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var cs := CollisionShape.new()
	var bs := BoxShape.new()
	bs.extents = Vector3(30, 0.5, 30)
	cs.shape = bs
	floor_body.add_child(cs)
	floor_body.translation = Vector3(0, -0.5, 0)
	world.add_child(floor_body)
	var player = load("res://scenes/player/Player.tscn").instance()
	world.add_child(player)
	player.global_transform.origin = Vector3(0, 2.0, 6.0)
	for i in range(8):
		for k in range(8):
			yield(get_tree(), "physics_frame")
		print("y=%.3f" % player.global_transform.origin.y, " onfloor=", player.is_on_floor(), " capsule_h=", player.capsule.shape.height, " shape_y=", player.capsule.translation.y)
	get_tree().quit()
