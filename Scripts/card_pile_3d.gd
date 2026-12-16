class_name CardPile3D
extends InteractiveElement3D

signal view_requested(collection_name: String, cards: Array[String])

const CARD_SCENE = preload("res://Scenes/card_3d.tscn")
const LAYER_CLEARANCE := 0.0054
const MIN_PICK_HEIGHT := 0.02

@export var start_marker: Marker3D
@export_enum("Player One:1", "Player Two:2") var owner_player: int = Definitions.PLAYER_ONE
@export var collection_name: String

var cards: Array[Card3D] = []

@onready var pick_shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	if start_marker:
		global_transform = start_marker.global_transform
	get_viewport().physics_object_picking = true
	_update_pick_shape()


func add_card(new_card: Card3D, yaw_angle = null) -> Card3D:
	if yaw_angle == null:
		yaw_angle = deg_to_rad(float(randi_range(-5, 5)))
		
	new_card.reparent(self, true)
	new_card.set_collision_layer_value(1, false)
	new_card.input_ray_pickable = false
	cards.append(new_card)
	new_card.setup(new_card.definition_id, owner_player)

	new_card.rotation = Vector3(Card3D.FACE_DOWN_PITCH, yaw_angle, 0.0)
	new_card.position.y = (cards.size() + 0.5) * LAYER_CLEARANCE

	_update_pick_shape()
	return new_card


func _update_pick_shape() -> void:
	var height := maxf(MIN_PICK_HEIGHT, cards.size() * LAYER_CLEARANCE)
	var box := pick_shape.shape as BoxShape3D
	box.size.y = height
	pick_shape.position.y = height * 0.5


func _input_event(
	_camera: Camera3D,
	event: InputEvent,
	_event_position: Vector3,
	_normal: Vector3,
	_shape_idx: int
) -> void:
	handle_interaction(event)

func handle_interaction(event: InputEvent) -> void:
	if owner_player != Definitions.PLAYER_ONE:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var definition_ids: Array[String] = []
		for card in cards:
			definition_ids.append(card.definition_id)
		view_requested.emit(collection_name, definition_ids)

func get_new_card_position() -> Vector3:
	return Vector3(global_position.x, pick_shape.global_position.y + (pick_shape.shape as BoxShape3D).size.y / 2 + LAYER_CLEARANCE, global_position.z)
