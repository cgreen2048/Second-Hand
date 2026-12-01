class_name Hand3D
extends Node3D

@export var start_marker : Marker3D
@export var draw_card_marker : Marker3D
@export var player_number: int = 1

const CARD_SCENE_PATH = "res://Scenes/card_3d.tscn"
# Cards are 0.39 units wide. Leave a small gap between them.
const CARD_SPACING := 0.42
const DECK_LIFT := 0.14
const HAND_ENTRY_HEIGHT := 0.11


@onready var deck : Deck3D = $"../Deck"
@onready var discard_pile : CardPile3D = $"../DiscardPile"
@onready var graveyard : CardPile3D = $"../Graveyard"
var hand: Array[Card3D] = []
var drawing_cards: Array[Card3D] = []

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if start_marker:
		global_transform = start_marker.global_transform


func add_card_to_hand(new_card: Card3D) -> Card3D:
	var deck_pose := new_card.transform
	add_child(new_card)
	new_card.global_transform = deck_pose
	new_card.input_ray_pickable = false
	hand.append(new_card)
	drawing_cards.append(new_card)
	update_card_positions()
	animate_draw(new_card)
	return new_card


func animate_draw(card: Card3D) -> void:
	var lifted_position = card.global_position + Vector3.UP * DECK_LIFT
	var deck_rotation = card.global_basis.get_rotation_quaternion()
	var hand_rotation = global_basis.get_rotation_quaternion()
	var entry_position = draw_card_marker.global_position

	var draw_tween := card.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	card.movement_tween = draw_tween
	draw_tween.tween_property(card, "global_position", lifted_position, 0.5)
	draw_tween.tween_method(func(progress: float) -> void:
		var orientation := Basis(deck_rotation.slerp(hand_rotation, progress))
		card.global_transform = Transform3D(orientation, lifted_position.lerp(entry_position, progress))
	, 0.0, 1.0, 0.5)
	draw_tween.tween_interval(0.5)
	draw_tween.tween_method(
		func(progress: float) -> void:
			var slot_position := get_card_position(hand.find(card))
			card.global_position = entry_position.lerp(slot_position, progress)
	, 0.0, 1.0, 0.3)
	draw_tween.finished.connect(func() -> void:
		drawing_cards.erase(card)
		update_card_positions()
		card.input_ray_pickable = true
	)


func animate_discard(card: Card3D) -> void:
	var pushed_position = card.global_position + Vector3(0,0.3,- 0.5)
	var card_rotation = card.global_basis.get_rotation_quaternion()
	
	var pile_rotation := discard_pile.global_basis.get_rotation_quaternion()
	var yaw_angle = deg_to_rad(float(randi_range(-5, 5)))
	var yaw = Quaternion(Vector3.UP, yaw_angle)
	var face_down_pitch := Quaternion(Vector3.RIGHT, -PI / 2.0)
	var discard_pile_rotation = yaw * pile_rotation * face_down_pitch
	var discard_pile_position = discard_pile.get_new_card_position()

	var discard_tween = card.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	card.movement_tween = discard_tween
	discard_tween.tween_property(card, "global_position", pushed_position, 0.5)
	discard_tween.tween_method(
		func(progress: float) -> void:
			var orientation = Basis(card_rotation.slerp(discard_pile_rotation, progress))
			card.global_transform = Transform3D(orientation, pushed_position.lerp(discard_pile_position, progress))
	, 0.0, 1.0, 0.5)
	discard_tween.finished.connect(
		func() -> void:
			drawing_cards.erase(card)
			update_card_positions()
			discard_pile.add_card(card, yaw_angle)
	)

func remove_card_from_hand(card: Card3D):
	if drawing_cards.has(card):
		card.movement_tween.kill()
		drawing_cards.erase(card)
	hand.erase(card)
	update_card_positions()


func discard_card(card : Card3D):
	# The departing card no longer participates in mouse picking.
	card.input_ray_pickable = false
	card.collision_layer = 0
	drawing_cards.append(card)
	remove_card_from_hand(card)
	animate_discard(card)

func send_card_to_graveyard(card : Card3D):
	graveyard.add_card(card)
	remove_card_from_hand(card)
	card.stored_position = graveyard.global_position
	
	await card.movement_tween.finished
	card.queue_free()

func get_card_position(index: int) -> Vector3:
	var horizontal_offset := (index - (hand.size() - 1) / 2.0) * CARD_SPACING
	return global_position + Vector3.RIGHT * horizontal_offset


func update_card_positions():
	for index in range(hand.size()):
		var card := hand[index]
		if drawing_cards.has(card):
			continue
		card.stored_position = get_card_position(index)
		card.rotation = Vector3.ZERO


func get_size() -> int:
	return hand.size()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
