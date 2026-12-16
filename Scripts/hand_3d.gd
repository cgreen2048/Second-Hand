class_name Hand3D
extends Node3D

@export var start_marker : Marker3D
@export var draw_card_marker : Marker3D
@export var player_number: int = 1

const CARD_SCENE_PATH = "res://Scenes/card_3d.tscn"
# Cards are 0.39 units wide. Leave a small gap between them.
const CARD_SPACING := 0.42
const DECK_LIFT := 0.2
const DECK_SLIDE := 0.5


@onready var deck : Deck3D = $"../Deck"
@onready var discard_pile : CardPile3D = $"../DiscardPile"
@onready var graveyard : CardPile3D = $"../Graveyard"
var hand: Array[Card3D] = []
var drawing_cards: Array[Card3D] = []

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if start_marker:
		global_transform = start_marker.global_transform


func add_card_to_hand(new_card: Card3D) -> Tween:
	var deck_pose := new_card.transform
	add_child(new_card)
	new_card.global_transform = deck_pose
	new_card.input_ray_pickable = false
	new_card.set_collision_layer_value(1, false)
	hand.append(new_card)
	drawing_cards.append(new_card)
	update_card_positions()
	return animate_draw(new_card)

func place_card(card: Card3D, card_slot: CardSlot3D) -> void:
	remove_card_from_hand(card)
	await animate_placement(card, card_slot)

func animate_draw(card: Card3D) -> Tween:
	var card_position = card.global_position
	var card_rotation = card.global_basis.get_rotation_quaternion()
	
	var hand_rotation = global_basis.get_rotation_quaternion()
	var hand_position := get_card_position(hand.find(card))
	
	var lifted_position = card_position + Vector3.UP * DECK_LIFT
	lifted_position = lifted_position + Vector3.BACK * DECK_SLIDE if card.player_number == Definitions.PLAYER_ONE else lifted_position + Vector3.FORWARD * DECK_SLIDE 
	var focus_position = draw_card_marker.global_position

	var draw_tween := card.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	card.movement_tween = draw_tween
	
	draw_tween.tween_method(
		func(progress: float) -> void:
			var a = card_position.lerp(lifted_position, progress)
			var b = lifted_position.lerp(focus_position, progress)
			var position = a.lerp(b, progress)
			
			var turn_progress = smoothstep(0.25, 1.0, progress)
			var rotation = card_rotation.slerp(hand_rotation, turn_progress)
			
			card.global_transform = Transform3D(Basis(rotation), position), 
		0.0, 1.0, 0.75
	)
	
	draw_tween.tween_interval(0.375)
	draw_tween.tween_method(
		func(progress: float) -> void:
			card.global_position = focus_position.lerp(hand_position, progress)
	, 0.0, 1.0, 0.5)
	draw_tween.finished.connect(func() -> void:
		drawing_cards.erase(card)
		update_card_positions()
		card.set_collision_layer_value(1, true)
		card.input_ray_pickable = true
	)
	return draw_tween


func animate_discard(card: Card3D) -> Tween:
	var card_position = card.global_position
	var card_rotation = card.global_basis.get_rotation_quaternion()
	
	var pile_rotation := discard_pile.global_basis.get_rotation_quaternion()
	var yaw_angle = deg_to_rad(float(randi_range(-5, 5)))
	var yaw = Quaternion(Vector3.UP, yaw_angle)
	var face_down_pitch := Quaternion(Vector3.RIGHT, Card3D.FACE_DOWN_PITCH)
	var discard_pile_rotation = yaw * pile_rotation * face_down_pitch
	var discard_pile_position = discard_pile.get_new_card_position()
	
	var push = -0.3 if card.player_number == Definitions.PLAYER_ONE else 0.3
	var pushed_position =  card_position + Vector3(0,0.2,push)
	var raised_position = pushed_position.lerp(discard_pile_position, 0.5)

	var discard_tween := card.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	card.movement_tween = discard_tween

	discard_tween.tween_method(
		func(progress: float) -> void:
			var position = card_position.bezier_interpolate(pushed_position, raised_position, discard_pile_position, progress)
			
			var turn_progress := smoothstep(0.25, 1.0, progress)
			var rotation = card_rotation.slerp(discard_pile_rotation, turn_progress)
			
			card.global_transform = Transform3D(Basis(rotation), position), 
		0.0, 1.0, 1.0
	)
	discard_tween.finished.connect(
		func() -> void:
			discard_pile.add_card(card, yaw_angle)
	)
	return discard_tween

func animate_placement(card: Card3D, card_slot: CardSlot3D) -> void:
	var card_position := card.global_position
	var card_rotation := card.global_basis.get_rotation_quaternion()
	
	var card_slot_position := card_slot.global_position
	var card_slot_rotation := card_slot.global_basis.get_rotation_quaternion()
	
	var raised_position := card_position.lerp(card_slot_position, 0.75)

	var placement_tween := card.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	card.movement_tween = placement_tween
	placement_tween.tween_method(
		func(progress: float) -> void:
			var a = card_position.lerp(raised_position, progress)
			var b = raised_position.lerp(card_slot_position, progress)
			var position = a.lerp(b, progress)
			
			var turn_progress = smoothstep(0.0, 0.75, progress)
			var rotation = card_rotation.slerp(card_slot_rotation, turn_progress)
			
			card.global_transform = Transform3D(Basis(rotation), position), 
		0.0, 1.0, 0.5
	)
	
	await placement_tween.finished


func remove_card_from_hand(card: Card3D):
	if drawing_cards.has(card):
		card.movement_tween.kill()
		drawing_cards.erase(card)
	hand.erase(card)
	update_card_positions()


func discard_card(card: Card3D) -> void:
	# The departing card no longer participates in mouse picking.
	card.input_ray_pickable = false
	card.collision_layer = 0
	remove_card_from_hand(card)
	var discard_tween := animate_discard(card)
	await discard_tween.finished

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
