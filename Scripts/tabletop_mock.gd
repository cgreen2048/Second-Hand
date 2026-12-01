extends Node3D

const SEATED := Vector3(0, 3.2, 5.8)
const OVERHEAD := Vector3(0, 7.25, 0)
const LOOK_AT := Vector3(0, 0, 0.5)
const CARD_ART := preload("res://textures/Knight.png")

var camera := Camera3D.new()
var card := Node3D.new()
var slots: Array[MeshInstance3D] = []
var selected_slot := 1
var hovered_slot := -1
var overhead := false
var camera_motion: Tween
var card_motion: Tween
var view_button := Button.new()
var status_label := Label.new()
var slot_material := flat_material(Color("#484043"))
var active_material := flat_material(Color("#a28a64"))
var hover_material := flat_material(Color("#d7bc8a"))


func _ready() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#d9c8b5")
	world.environment.ambient_light_energy = 0.58
	add_child(world)

	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-55, -28, 0)
	lamp.light_color = Color("#ffe6c8")
	lamp.shadow_enabled = true
	add_child(lamp)
	box(self, Vector3(8.1, 0.24, 5.35), Vector3(0, -0.15, 0), Color("#392b27"))
	box(self, Vector3(6.4, 0.035, 3.85), Vector3(0, -0.014, 0), Color("#242129"))
	for row in range(2):
		for column in range(4):
			var center := Vector3((column - 1.5) * 1.38, 0, 0.95 - row * 1.9)
			var outline := quad(self, Vector2(1.11, 1.62), center + Vector3.UP * 0.007, slot_material)
			slots.append(outline)
			quad(self, Vector2(1.06, 1.57), center + Vector3.UP * 0.009, flat_material(Color("#2d2931")))

	add_child(card)
	var face := flat_material(Color.WHITE)
	face.albedo_texture = CARD_ART
	face.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	face.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad(card, Vector2(0.91, 1.35), Vector3.ZERO, face)
	var back := flat_material(Color.WHITE)
	back.albedo_texture = preload("res://textures/CardBack.png")
	back.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad(card, Vector2(0.91, 1.35), Vector3.ZERO, back).rotation_degrees.x = 90
	card.position = slots[selected_slot].position + Vector3.UP * 0.014

	add_child(camera)
	camera.fov = 46
	camera.current = true
	camera.global_transform = Transform3D(Basis.IDENTITY, SEATED).looking_at(LOOK_AT)
	make_hud()
	refresh_slots()



func flat_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func box(parent: Node3D, size: Vector3, position: Vector3, color: Color) -> void:
	var surface := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	surface.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	surface.material_override = material
	parent.add_child(surface)
	surface.position = position


func quad(parent: Node3D, size: Vector2, position: Vector3, material: Material) -> MeshInstance3D:
	var surface := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = size
	surface.mesh = mesh
	surface.material_override = material
	parent.add_child(surface)
	surface.position = position
	surface.rotation_degrees.x = -90
	return surface


func make_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	var title := Label.new()
	title.text = "Second Hand"
	title.position = Vector2(30, 22)
	title.add_theme_font_size_override("font_size", 26)
	hud.add_child(title)
	status_label.position = Vector2(31, 58)
	status_label.modulate = Color("#c7b9aa")
	status_label.text = "Seated view · Click a near-side slot to move the card"
	hud.add_child(status_label)
	hud.add_child(view_button)
	view_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	view_button.offset_left = -200
	view_button.offset_right = -30
	view_button.offset_top = 26
	view_button.offset_bottom = 65
	view_button.text = "Overhead view  [Space]"
	view_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	view_button.focus_mode = Control.FOCUS_NONE
	view_button.pressed.connect(toggle_view)


func toggle_view() -> void:
	overhead = not overhead
	if camera_motion:
		camera_motion.kill()
	var target: Transform3D
	if overhead:
		target = Transform3D(Basis(Vector3.RIGHT, -PI / 2), OVERHEAD)
	else:
		target = Transform3D(Basis.IDENTITY, SEATED).looking_at(LOOK_AT)
	camera_motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	camera_motion.tween_property(camera, "global_transform", target, 0.8)
	view_button.text = "Seated view  [Space]" if overhead else "Overhead view  [Space]"
	var view_name := "Overhead" if overhead else "Seated"
	status_label.text = view_name + " view · Click a near-side slot to move the card"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		toggle_view()
		get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var index := slot_at(event.position)
		if index >= 0:
			move_card(index)


func _process(_delta: float) -> void:
	var index := slot_at(get_viewport().get_mouse_position())
	if index != hovered_slot:
		hovered_slot = index
		refresh_slots()


func slot_at(screen_position: Vector2) -> int:
	if camera_motion and camera_motion.is_running():
		return -1
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	var point = Plane(Vector3.UP, 0.01).intersects_ray(origin, direction)
	if point == null:
		return -1
	for index in range(4):
		var offset: Vector3 = point - slots[index].position
		if absf(offset.x) <= 0.555 and absf(offset.z) <= 0.81:
			return index
	return -1


func refresh_slots() -> void:
	for index in range(slots.size()):
		var material := slot_material
		if index == hovered_slot:
			material = hover_material
		elif index == selected_slot:
			material = active_material
		slots[index].material_override = material


func move_card(index: int) -> void:
	if index == selected_slot:
		return
	selected_slot = index
	refresh_slots()
	if card_motion:
		card_motion.kill()
	var destination := slots[index].position + Vector3.UP * 0.014
	card_motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	card_motion.tween_property(card, "position", destination + Vector3.UP * 0.23, 0.24)
	card_motion.tween_property(card, "position", destination, 0.17)
