extends Node
# Audio buses, pooled 2D sound effects, 3D positional sounds and ambience loops.

const SFX_DIR := "res://assets/audio/"
const POOL_SIZE := 14
const BUSES := ["Music", "SFX", "Environment"]

var _streams := {}
var _pool := []
var _pool_index := 0
var _ambience: AudioStreamPlayer
var _music: AudioStreamPlayer
var _ambience_name := ""
var _last_played := {}

func _ready() -> void:
	pause_mode = PAUSE_MODE_PROCESS
	_setup_buses()
	_load_streams()
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_ambience = AudioStreamPlayer.new()
	_ambience.bus = "Environment"
	add_child(_ambience)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	apply_volumes()

func _setup_buses() -> void:
	for bus_name in BUSES:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.get_bus_count()
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")

func _load_streams() -> void:
	var names := [
		"ui_hover", "ui_click", "ui_back", "jump", "land", "respawn",
		"hand_wood", "hand_stone", "hand_metal", "hand_grass", "hand_release",
		"infect", "round_start", "round_end", "player_join", "player_leave",
		"amb_forest", "amb_caves", "amb_city", "music_menu",
	]
	for n in names:
		# All audio is recorded Ogg Vorbis (CC0): Kenney effects and OpenGameArt ambience/music.
		var path: String = SFX_DIR + n + ".ogg"
		if not ResourceLoader.exists(path):
			path = SFX_DIR + n + ".wav"
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
		else:
			push_warning("PRIMATE RUSH: missing audio " + path)

func apply_volumes() -> void:
	for bus_name in ["Master", "Music", "SFX", "Environment"]:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx < 0:
			continue
		var v: float = Constants.audio_volume.get(bus_name, 0.8)
		AudioServer.set_bus_mute(idx, v <= 0.001)
		AudioServer.set_bus_volume_db(idx, linear2db(max(v, 0.0001)))

func set_volume(bus_name: String, value: float) -> void:
	Constants.audio_volume[bus_name] = clamp(value, 0.0, 1.0)
	apply_volumes()
	if SaveManager:
		SaveManager.save_settings()

func play(name: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not _streams.has(name):
		return
	var p: AudioStreamPlayer = _pool[_pool_index]
	_pool_index = (_pool_index + 1) % _pool.size()
	p.stream = _streams[name]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()

# Rate limited so rapid hand contacts do not stack into noise.
func play_limited(name: String, min_interval := 0.06, volume_db := 0.0, pitch := 1.0) -> void:
	var now := OS.get_ticks_msec() / 1000.0
	if _last_played.has(name) and now - _last_played[name] < min_interval:
		return
	_last_played[name] = now
	play(name, volume_db, pitch)

func play_3d(name: String, world_pos: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	if not _streams.has(name):
		return
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		play(name, volume_db, pitch)
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = _streams[name]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.max_distance = 40.0
	p.unit_db = 6.0
	p.bus = "SFX"
	tree.current_scene.add_child(p)
	p.global_transform.origin = world_pos
	p.play()
	p.connect("finished", p, "queue_free")

func surface_sound(surface: String) -> String:
	match surface:
		"wood":
			return "hand_wood"
		"metal":
			return "hand_metal"
		"grass", "dirt":
			return "hand_grass"
		_:
			return "hand_stone"

func play_hand_contact(surface: String, world_pos: Vector3, strength := 1.0) -> void:
	var snd := surface_sound(surface)
	play_limited(snd, 0.05, -6.0 + clamp(strength, 0.0, 1.0) * 4.0, rand_range(0.92, 1.08))

func play_ambience(map_name: String) -> void:
	var track := "amb_" + map_name
	if not _streams.has(track):
		track = "amb_forest"
	if _ambience_name == track and _ambience.playing:
		return
	_ambience_name = track
	var stream = _streams[track]
	_set_loop(stream, true)
	_ambience.stream = stream
	_ambience.volume_db = -6.0
	_ambience.play()

func play_music_menu() -> void:
	if _music.playing:
		return
	var stream = _streams.get("music_menu")
	if stream == null:
		return
	_set_loop(stream, true)
	_music.stream = stream
	_music.volume_db = -10.0
	_music.play()

func stop_music() -> void:
	if _music.playing:
		_music.stop()

func _set_loop(stream, looping: bool) -> void:
	if stream is AudioStreamOGGVorbis:
		stream.loop = looping
		return
	if stream is AudioStreamMP3:
		stream.loop = looping
		return
	if stream is AudioStreamSample:
		stream.loop_mode = AudioStreamSample.LOOP_FORWARD if looping else AudioStreamSample.LOOP_DISABLED
		if looping:
			stream.loop_end = stream.get_length() * stream.mix_rate
