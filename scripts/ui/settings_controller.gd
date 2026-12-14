extends Control
# Settings screen. Every control writes through to the live game: resolution and
# display mode go to the window, audio to the buses, graphics to lights and MSAA.

signal back_pressed

var _built := false

func _ready() -> void:
	_build()

func _build() -> void:
	if _built:
		return
	_built = true
	UIKit.full_rect(self)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.05, 0.96)
	UIKit.full_rect(bg)
	add_child(bg)
	var center := UIKit.center_container()
	add_child(center)
	var panel := UIKit.panel()
	center.add_child(panel)
	var v := UIKit.vbox(10)
	panel.add_child(v)
	var head := UIKit.label("SETTINGS", 34, UIKit.ACCENT)
	v.add_child(head)
	v.add_child(UIKit.spacer(6))

	var res_names := []
	for r in Constants.RESOLUTIONS:
		res_names.append("%dx%d" % [int(r.x), int(r.y)])
	var res_opt := UIKit.option_button(res_names, Constants.resolution_index)
	res_opt.connect("item_selected", self, "_on_resolution")
	v.add_child(UIKit.row("Resolution", res_opt))

	var disp_opt := UIKit.option_button(Constants.DISPLAY_MODES, Constants.DISPLAY_MODES.find(Constants.display_mode))
	disp_opt.connect("item_selected", self, "_on_display_mode")
	v.add_child(UIKit.row("Display mode", disp_opt))

	var vsync_cb := UIKit.check_box("VSync", Constants.vsync)
	vsync_cb.connect("toggled", self, "_on_vsync")
	v.add_child(UIKit.row("VSync", vsync_cb))

	var quality_opt := UIKit.option_button(Constants.QUALITY_LEVELS, Constants.QUALITY_LEVELS.find(Constants.graphics_quality))
	quality_opt.connect("item_selected", self, "_on_quality")
	v.add_child(UIKit.row("Graphics quality", quality_opt))

	var shadow_opt := UIKit.option_button(Constants.SHADOW_LEVELS, Constants.SHADOW_LEVELS.find(Constants.shadow_level))
	shadow_opt.connect("item_selected", self, "_on_shadows")
	v.add_child(UIKit.row("Shadows", shadow_opt))

	var view_opt := UIKit.option_button(Constants.VIEW_DISTANCES, Constants.VIEW_DISTANCES.find(Constants.view_distance))
	view_opt.connect("item_selected", self, "_on_view_distance")
	v.add_child(UIKit.row("View distance", view_opt))

	var fps_names := []
	for f in Constants.FPS_LIMITS:
		fps_names.append("Unlimited" if int(f) == 0 else str(f))
	var fps_index := Constants.FPS_LIMITS.find(Constants.fps_limit)
	if fps_index < 0:
		fps_index = 1
	var fps_opt := UIKit.option_button(fps_names, fps_index)
	fps_opt.connect("item_selected", self, "_on_fps")
	v.add_child(UIKit.row("FPS limit", fps_opt))

	var sens := UIKit.slider(0.0005, 0.006, 0.0001, Constants.mouse_sensitivity)
	sens.connect("value_changed", self, "_on_sensitivity")
	v.add_child(UIKit.row("Mouse sensitivity", sens))

	var smooth := UIKit.check_box("Smooth camera", Constants.smooth_camera)
	smooth.connect("toggled", self, "_on_smooth")
	v.add_child(UIKit.row("Camera", smooth))

	v.add_child(UIKit.spacer(8))
	v.add_child(UIKit.label("AUDIO", 20, UIKit.ACCENT))
	for bus in ["Master", "Music", "SFX", "Environment"]:
		var s := UIKit.slider(0.0, 1.0, 0.01, float(Constants.audio_volume.get(bus, 0.8)))
		s.connect("value_changed", self, "_on_volume", [bus])
		v.add_child(UIKit.row(bus + " volume", s))

	v.add_child(UIKit.spacer(10))
	var back := UIKit.button("BACK", Vector2(220, 44))
	back.connect("pressed", self, "_on_back")
	v.add_child(back)

func _save() -> void:
	SaveManager.save_settings()

func _on_resolution(index: int) -> void:
	Constants.resolution_index = index
	SaveManager.apply_video_settings()
	_save()

func _on_display_mode(index: int) -> void:
	Constants.display_mode = Constants.DISPLAY_MODES[index]
	SaveManager.apply_video_settings()
	_save()

func _on_vsync(pressed: bool) -> void:
	Constants.vsync = pressed
	SaveManager.apply_video_settings()
	_save()

func _on_quality(index: int) -> void:
	Constants.graphics_quality = Constants.QUALITY_LEVELS[index]
	_apply_graphics()
	_save()

func _on_shadows(index: int) -> void:
	Constants.shadow_level = Constants.SHADOW_LEVELS[index]
	_apply_graphics()
	_save()

func _on_view_distance(index: int) -> void:
	Constants.view_distance = Constants.VIEW_DISTANCES[index]
	_apply_graphics()
	_save()

func _on_fps(index: int) -> void:
	Constants.fps_limit = int(Constants.FPS_LIMITS[index])
	Engine.target_fps = Constants.fps_limit
	_save()

func _on_sensitivity(value: float) -> void:
	Constants.mouse_sensitivity = value
	for p in get_tree().get_nodes_in_group("players"):
		if p is PlayerController and p.camera_controller != null:
			p.camera_controller.sensitivity = value
	_save()

func _on_smooth(pressed: bool) -> void:
	Constants.smooth_camera = pressed
	for p in get_tree().get_nodes_in_group("players"):
		if p is PlayerController and p.camera_controller != null:
			p.camera_controller.smooth = pressed
	_save()

func _on_volume(value: float, bus: String) -> void:
	AudioManager.set_volume(bus, value)

func _apply_graphics() -> void:
	var vp := get_viewport()
	match Constants.graphics_quality:
		"Very Low":
			vp.msaa = Viewport.MSAA_DISABLED
			vp.shadow_atlas_size = 512
		"Low":
			vp.msaa = Viewport.MSAA_DISABLED
			vp.shadow_atlas_size = 1024
		"Medium":
			vp.msaa = Viewport.MSAA_2X
			vp.shadow_atlas_size = 2048
		_:
			vp.msaa = Viewport.MSAA_4X
			vp.shadow_atlas_size = 2048
	for light in get_tree().get_nodes_in_group("map_light"):
		if light is Light:
			light.shadow_enabled = Constants.shadow_level != "Off" and Constants.graphics_quality in ["Medium", "High"]

func _on_back() -> void:
	emit_signal("back_pressed")
