class_name Deck3D
extends InteractiveElement3D

signal view_requested(collection_name: String, cards: Array[String])

const CARD_SCENE = preload("res://Scenes/card_3d.tscn")
# Match the card's 0.58 m depth and include clearance for its artwork.
const LAYER_CLEARANCE := 0.0054
const STARTING_DECK_SIZE := 30
const MAX_COPIES_PER_CARD := 2

@export var start_marker: Marker3D
@export_enum("Player One:1", "Player Two:2") var owner_player: int = Definitions.PLAYER_ONE

var deck: Array[Card3D] = []

# Used to adjust the collision box of Deck when cards added to/removed from it
@onready var pick_shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	if start_marker:
		global_transform = start_marker.global_transform
	get_viewport().physics_object_picking = true
	generate_random_card_deck()


static func shuffled_card_ids() -> Array[String]:
	var card_pool: Array[String] = []
	for definition_id in Definitions.CARDS:
		for copy_index in range(MAX_COPIES_PER_CARD):
			card_pool.append(definition_id)
	assert(card_pool.size() >= STARTING_DECK_SIZE, "Not enough unique cards to generate a full deck.")
	card_pool.shuffle()
	return card_pool.slice(0, STARTING_DECK_SIZE)


func generate_random_card_deck() -> void:
	for card in deck:
		remove_child(card)
		card.queue_free()
	deck.clear()

	var height := LAYER_CLEARANCE * 0.5
	for definition_id in shuffled_card_ids():
		var tilt := deg_to_rad(float(randi_range(-1, 1)))
		var card := CARD_SCENE.instantiate() as Card3D
		card.setup(definition_id, owner_player)
		card.rotation = Vector3(Card3D.FACE_DOWN_PITCH, tilt, 0.0)
		card.position.y = height
		card.set_collision_layer_value(1, false)
		card.input_ray_pickable = false
		add_child(card)
		deck.append(card)
		height += LAYER_CLEARANCE
	_update_pick_shape()


func refill_from_discard(discard_pile: CardPile3D) -> void:
	deck.assign(discard_pile.cards)
	discard_pile.cards.clear()
	discard_pile._update_pick_shape()
	deck.shuffle()
	for index in range(deck.size()):
		var card := deck[index]
		card.reparent(self, false)
		card.position = Vector3.UP * ((index + 0.5) * LAYER_CLEARANCE)
	_update_pick_shape()


# Keep the deck pose in world space while the card is between parents.
func draw_card() -> Card3D:
	if deck.is_empty():
		return null
	var card: Card3D = deck.pop_back()
	var deck_pose := card.global_transform
	remove_child(card)
	card.transform = deck_pose
	card.set_collision_layer_value(1, true)
	card.input_ray_pickable = true
	_update_pick_shape()
	return card


func _update_pick_shape() -> void:
	# Allow for the raised edge of a card tilted by up to five degrees.
	var height := deck.size() * LAYER_CLEARANCE + 0.026 if not deck.is_empty() else 0.02
	var box := pick_shape.shape as BoxShape3D
	box.size.y = height
	pick_shape.position.y = height * 0.5


func handle_interaction(event: InputEvent) -> void:
	if owner_player != Definitions.PLAYER_ONE:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var cards: Array[String] = []
		for card in deck:
			cards.append(card.definition_id)
		view_requested.emit("Deck", cards)
