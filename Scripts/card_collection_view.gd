class_name CardCollectionView
extends Control

signal card_hovered(card: Node)
signal card_unhovered(card: Node)

const CARD_SCENE = preload("res://Scenes/card.tscn")
const CARD_3D_SCENE = preload("res://Scenes/card_3d.tscn")
const PREVIEW_SIZE := Vector2i(92, 134)
const PREVIEW_RENDER_SCALE := 3

@onready var card_rows : VBoxContainer = $ScrollContainer/MarginContainer/CardRows
@onready var collection_name_label : Label = $ScrollContainer/MarginContainer/CardRows/CollectionName

func open_card_collection(collection_name: String, cards: Array[String], use_3d: bool = false) -> void:
	collection_name_label.text = collection_name
	for row in card_rows.get_children():
		if row != collection_name_label:
			card_rows.remove_child(row)
			row.queue_free()

	# Sort by visible name to conceal the deck's draw order.
	var sorted_cards = cards.duplicate()
	sorted_cards.sort_custom(func(a: String, b: String) -> bool:
		return Definitions.CARDS[a]["display_name"].naturalnocasecmp_to(
			Definitions.CARDS[b]["display_name"]) < 0
	)

	var current_row : HBoxContainer

	for i in range(sorted_cards.size()):
		if i % 4 == 0:
			current_row = HBoxContainer.new()
			current_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			current_row.add_theme_constant_override("separation", 16)
			current_row.alignment = BoxContainer.ALIGNMENT_CENTER
			card_rows.add_child(current_row)

		var card_holder := Control.new()
		card_holder.custom_minimum_size = Vector2(PREVIEW_SIZE) if use_3d else Vector2(50, 70)
		current_row.add_child(card_holder)

		var card: Node
		if use_3d:
			card = _add_3d_preview(card_holder, sorted_cards[i])
		else:
			card = _add_2d_preview(card_holder, sorted_cards[i])
		card_holder.mouse_filter = Control.MOUSE_FILTER_STOP
		card_holder.mouse_entered.connect(card_hovered.emit.bind(card))
		card_holder.mouse_exited.connect(card_unhovered.emit.bind(card))


func _add_2d_preview(holder: Control, definition_id: String) -> Card:
	var card := CARD_SCENE.instantiate() as Card
	card.setup(definition_id, Definitions.PLAYER_ONE)
	card.collision_layer = 0
	card.collision_mask = 0
	card.input_pickable = false
	card.position = holder.custom_minimum_size / 2.0
	holder.add_child(card)
	for control in card.find_children("*", "Control", true, false):
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


func _add_3d_preview(holder: Control, definition_id: String) -> Card3D:
	var render_size := PREVIEW_SIZE * PREVIEW_RENDER_SCALE
	var preview := SubViewportContainer.new()
	# Render the small 3D labels at higher resolution while keeping the same grid footprint.
	preview.size = Vector2(render_size)
	preview.scale = Vector2.ONE / float(PREVIEW_RENDER_SCALE)
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(preview)

	var viewport := SubViewport.new()
	viewport.size = render_size
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.gui_disable_input = true
	preview.add_child(viewport)

	# Card3D's front faces +Z in its default pose.
	var camera := Camera3D.new()
	camera.position.z = 1.0
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.64
	camera.current = true
	viewport.add_child(camera)
	viewport.add_child(DirectionalLight3D.new())

	var card := CARD_3D_SCENE.instantiate() as Card3D
	card.setup(definition_id, Definitions.PLAYER_ONE)
	card.collision_layer = 0
	card.collision_mask = 0
	card.input_ray_pickable = false
	viewport.add_child(card)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	return card
