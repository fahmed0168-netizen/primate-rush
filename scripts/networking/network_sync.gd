extends Node
class_name NetworkSync
# Packs the local player's authoritative-ish movement state for the server and
# flags teleports (respawns) so the server's speed check does not reject them.

var player: PlayerController
var _accum := 0.0
var _was_teleport := false

func setup(local_player: PlayerController) -> void:
	player = local_player
	if player != null and not player.is_connected("respawned", self, "_on_respawn"):
		player.connect("respawned", self, "_on_respawn")

func _on_respawn() -> void:
	_was_teleport = true

func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or not player.is_local:
		return
	_accum += delta
	if _accum < 1.0 / Constants.SNAPSHOT_HZ:
		return
	_accum = 0.0
	NetworkManager.set_local_state(pack())

func pack() -> Dictionary:
	var hands := player.get_hand_state_names()
	var data := {
		"pos": player.global_transform.origin,
		"yaw": player.rotation.y,
		"pitch": player.camera_controller.get_pitch() if player.camera_controller != null else 0.0,
		"l_hand": player.left_hand.get_hand_world_position() if player.left_hand != null else Vector3.ZERO,
		"r_hand": player.right_hand.get_hand_world_position() if player.right_hand != null else Vector3.ZERO,
		"l_state": hands.get("left", "free"),
		"r_state": hands.get("right", "free"),
		"infected": player.is_infected,
		"name": player.player_name,
		"color": player.color_index,
		"tp": _was_teleport,
	}
	_was_teleport = false
	return data
