class_name Player3D
extends Node3D

@onready var hand: Hand3D = $Hand
@onready var deck: Deck3D = $Deck
@onready var graveyard: CardPile3D = $Graveyard
@onready var discard_pile: CardPile3D = $DiscardPile
#@onready var input_manager: InputManager3D = $InputManager

var hp : int = 24
var borrowed_time_payback : int = -1
var temporal_collapse_timer : int = -1
var time_actions_disabled: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


func draw_card() -> Tween:
	if deck.deck.is_empty():
		deck.refill_from_discard(discard_pile)
	var card := deck.draw_card()
	if card == null:
		return null
	return hand.add_card_to_hand(card)

func place_card(card: Card3D, card_slot: CardSlot3D) -> void:
	await hand.place_card(card, card_slot)


func move_card_to_graveyard(card : Card3D):
	graveyard.add_card(card)
	card.stored_position = graveyard.global_position
	
	await card.movement_tween.finished

func take_damage(attack : int):
	hp = max(hp - attack, 0)

func get_hp():
	return hp

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
