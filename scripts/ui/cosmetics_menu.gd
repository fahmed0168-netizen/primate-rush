extends MenuController
# COSMETICS: player name, 12 colors, 4 item categories with a live 3D preview.

var _preview_viewport: Viewport
var _preview_head: MeshInstance
var _preview_anchor: Spatial
var _preview_root: Spatial
var _name_edit: LineEdit
var _category := "hat"
var _item_box: VBoxContainer
var _color_box: GridContainer
var _tab_buttons := {}

func build() -> void:
	var root := UIKit.hbox(18)
	root.anchor_left = 0.5
	root.anchor_top = 0.5
	root.anchor_right = 0.5
	root.anchor_bottom = 0.5
	root.rect_position = Vector2(-480, -290)
	root.rect_min_size = Vector2(960, 580)
	add_child(root)

	var left := UIKit.panel()
	left.rect_min_size = Vector2(400, 560)
	root.add_child(left)
	var lv := UIKit.vbox(10)
	left.add_child(lv)
	lv.add_child(UIKit.label("PREVIEW", 20, UIKit.ACCENT))
	lv.add_child(_build_preview())
	_name_edit = UIKit.line_edit("Your name", Constants.player_name, 340)
	_name_edit.connect("text_changed", self, "_on_name_changed")
	lv.add_child(UIKit.label("Player name", 15, UIKit.MUTED))
	lv.add_child(_name_edit)
	lv.add_child(UIKit.label("Body color", 15, UIKit.MUTED))
	_color_box = GridContainer.new()
	_color_box.columns = 6
	_color_box.add_constant_override("h_separation", 6)
	_color_box.add_constant_override("v_separation", 6)
	lv.add_child(_color_box)
	_build_colors()

	var right := UIKit.panel()
	right.rect_min_size = Vector2(520, 560)
	root.add_child(right)
	var rv := UIKit.vbox(10)
	right.add_child(rv)
	rv.add_child(UIKit.title("COSMETICS", 30))
	var tabs := UIKit.hbox(8)
	for c in Cosmetics.CATEGORIES:
		var b := UIKit.button(Cosmetics.CATEGORY_NAMES[c], Vector2(118, 40))
		b.connect("pressed", self, "_on_tab", [c])
		tabs.add_child(b)
		_tab_buttons[c] = b
	rv.add_child(tabs)
	_item_box = UIKit.vbox(8)
	rv.add_child(_item_box)
	var unequip := UIKit.button("UNEQUIP THIS SLOT", Vector2(300, 42))
	unequip.connect("pressed", self, "_on_unequip")
	rv.add_child(unequip)
	var back := UIKit.button("BACK", Vector2(300, 44), true)
	back.connect("pressed", self, "_on_back")
	rv.add_child(back)
	_refresh_items()

func _build_preview() -> Control:
	var holder := Control.new()
	holder.rect_min_size = Vector2(360, 340)
	_preview_viewport = Viewport.new()
	_preview_viewport.size = Vector2(360, 340)
	_preview_viewport.own_world = true
	_preview_viewport.render_target_update_mode = Viewport.UPDATE_ALWAYS
	_preview_viewport.usage = Viewport.USAGE_3D
	add_child(_preview_viewport)
	var rect := TextureRect.new()
	rect.texture = _preview_viewport.get_texture()
	rect.rect_min_size = Vector2(360, 340)
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	holder.add_child(rect)
	_preview_root = Spatial.new()
	_preview_root.rotation.y = PI
	_preview_viewport.add_child(_preview_root)
	var cam := Camera.new()
	cam.translation = Vector3(0, 0.12, 1.45)
	_preview_root.add_child(cam)
	cam.current = true
	var light := DirectionalLight.new()
	light.rotation_degrees = Vector3(-45, 35, 0)
	light.light_energy = 1.2
	_preview_root.add_child(light)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.09, 0.10, 0.13)
	e.ambient_light_color = Color(0.6, 0.62, 0.7)
	e.ambient_light_energy = 1.0
	env.environment = e
	_preview_root.add_child(env)
	_preview_head = MeshInstance.new()
	var head_mesh := CubeMesh.new()
	head_mesh.size = Vector3(0.44, 0.40, 0.42)
	_preview_head.mesh = head_mesh
	_preview_root.add_child(_preview_head)
	_preview_anchor = Spatial.new()
	_preview_anchor.translation = Vector3(0, 0, 0)
	_preview_root.add_child(_preview_anchor)
	var pedestal := MeshInstance.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.28
	pm.bottom_radius = 0.32
	pm.height = 0.08
	pm.radial_segments = 12
	pedestal.mesh = pm
	pedestal.translation = Vector3(0, -0.26, 0)
	pedestal.material_override = Helpers.material(Color(0.2, 0.22, 0.26))
	_preview_root.add_child(pedestal)
	_refresh_preview()
	return holder

func _build_colors() -> void:
	for i in range(Constants.COLORS.size()):
		var b := Button.new()
		b.set_script(load("res://scripts/ui/ui_button.gd"))
		b.rect_min_size = Vector2(46, 46)
		b.add_stylebox_override("normal", UIKit.style_box(Constants.COLORS[i], 6, 2, Color(1, 1, 1, 0.15)))
		b.add_stylebox_override("hover", UIKit.style_box(Constants.COLORS[i].lightened(0.15), 6, 3, UIKit.ACCENT))
		b.add_stylebox_override("pressed", UIKit.style_box(Constants.COLORS[i].darkened(0.2), 6, 3, UIKit.ACCENT))
		b.connect("pressed", self, "_on_color", [i])
		_color_box.add_child(b)

func _refresh_preview() -> void:
	if _preview_head == null:
		return
	var color: Color = Constants.COLORS[clamp(Constants.player_color, 0, Constants.COLORS.size() - 1)]
	_preview_head.material_override = Helpers.material(color)
	Cosmetics.apply_to_character(_preview_anchor, Cosmetics.get_equipped())

func _refresh_items() -> void:
	if _item_box == null:
		return
	for c in _item_box.get_children():
		c.queue_free()
	for item in Cosmetics.items_in(_category):
		var id: String = item["id"]
		var equipped: bool = Cosmetics.equipped.get(_category, "") == id
		var label: String = item["name"] + "   [equipped]" if equipped else String(item["name"])
		var b := UIKit.button(label, Vector2(440, 44), equipped)
		b.connect("pressed", self, "_on_item", [id])
		_item_box.add_child(b)
	_refresh_preview()

func _on_tab(category: String) -> void:
	_category = category
	_refresh_items()

func _on_item(id: String) -> void:
	Cosmetics.toggle(_category, id)
	_refresh_items()

func _on_unequip() -> void:
	Cosmetics.unequip(_category)
	_refresh_items()

func _on_color(index: int) -> void:
	Constants.player_color = index
	SaveManager.save_settings()
	_refresh_preview()

func _on_name_changed(text: String) -> void:
	Constants.player_name = Helpers.sanitize_name(text)
	SaveManager.save_settings()

func _on_back() -> void:
	SaveManager.save_settings()
	go("main")

func _process(_delta: float) -> void:
	if _preview_anchor != null:
		_preview_root.rotation.y += 0.006
	if _preview_viewport != null and _preview_viewport.get_camera() == null and _preview_root != null:
		for c in _preview_root.get_children():
			if c is Camera:
				c.current = true
