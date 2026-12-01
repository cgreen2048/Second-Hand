class_name Player3D
extends Node3D

@onready var hand: Hand3D = $Hand
@onready var deck: Deck3D = $Deck
@onready var graveyard: CardPile3D = $Graveyard
@onready var discard_pile: CardPile3D = $DiscardPile
#@onready var input_manager: InputManager = $InputManager

var hp : int = 25
var borrowed_time_payback : int = -1
var temporal_collapse_timer : int = -1
var time_actions_disabled: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


func draw_card():
	var new_card = deck.draw_card()
	if new_card == null:
		deck.deck = discard_pile.discard_pile.duplicate()
		discard_pile.discard_pile.clear()
		deck.deck.shuffle()
		new_card = deck.draw_card() as Card3D

	if new_card == null:
		return
		
	hand.add_card_to_hand(new_card)
	
	#input_manager.register_card(new_card)

func discard_card():
	hand.discard_card(hand.hand[0])
	
func move_card_to_graveyard(card : Card3D):
	graveyard.add_card(card)
	card.stored_position = graveyard.global_position
	
	await card.movement_tween.finished
	card.queue_free()

func take_damage(attack : int):
	hp = max(hp - attack, 0)

func get_hp():
	return hp

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
