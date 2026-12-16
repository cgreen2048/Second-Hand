class_name FSM3D
extends Node3D

@export var game_manager : GameManager3D
@export var card_slots: Array[CardSlot3D]

var can_take_actions: bool = false
var can_choose_defense: bool = false
var discard_in_progress: bool = false

@onready var hand : Hand3D = $"../Hand"

var filled_slots: Array[CardSlot3D] = []
var empty_slots: Array[CardSlot3D] = []
var available_combat_slots: Array[CardSlot3D] = []
var available_attack_slots: Array[CardSlot3D] = []
var available_placement_slots: Array[CardSlot3D] = []
var borrowed_time_attacker: Card3D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

func take_turn_action(_actions_remaining: int):
	await get_tree().create_timer(1).timeout
	# A queued decision must not play a card after turn-end discarding begins.
	if game_manager.active_player != Definitions.PLAYER_TWO or game_manager.phase != GameManager.Phase.ACTION:
		return
	refresh_slots()

	var actions_remaining: int = game_manager.actions_remaining
	var strongest_attacker := get_strongest_attacker()
	if is_instance_valid(borrowed_time_attacker):
		var attacker := borrowed_time_attacker
		borrowed_time_attacker = null
		if actions_remaining > 0 and attacker.card_slot in available_attack_slots:
			if game_manager.request_attack_with_card_on_board(Definitions.PLAYER_TWO, attacker):
				return

	if game_manager.request_to_begin_time_action(Definitions.PLAYER_TWO):
		if actions_remaining == 0 and strongest_attacker != null and strongest_attacker.attack > game_manager.player.get_hp():
			if game_manager.request_borrowed_time(Definitions.PLAYER_TWO):
				borrowed_time_attacker = strongest_attacker
				return
		elif actions_remaining > 0 and game_manager.opponent.get_hp() > 2:
			for slot in game_manager.board.p1_card_slots:
				if slot.time_stopped == 0 and slot.card_in_slot != null and Definitions.SpecialEffects.BONUS in slot.card_in_slot.special_effects:
					if await game_manager.request_time_stop(slot):
						return

	if actions_remaining > 0 and strongest_attacker != null:
		if not game_manager.board.p1_card_slots.any(func(slot: CardSlot3D) -> bool: return slot.card_in_slot != null):
			game_manager.request_attack_with_card_on_board(Definitions.PLAYER_TWO, strongest_attacker)
			return

	if actions_remaining >= 2 and not available_placement_slots.is_empty() and not hand.hand.is_empty():
		place_random_card()
	elif actions_remaining >= 1 and not available_attack_slots.is_empty():
		attack_with_random_card_on_board()
	else:
		end_turn()

func get_strongest_attacker() -> Card3D:
	var strongest: Card3D
	for slot in available_attack_slots:
		var card := slot.card_in_slot
		if strongest == null or card.attack > strongest.attack:
			strongest = card
	return strongest

func place_random_card():
	var card_to_place = hand.hand[randi_range(0, hand.hand.size() - 1)]
	var chosen_slot = available_placement_slots[randi_range(0, available_placement_slots.size() - 1)]
	
	await game_manager.request_card_placement(Definitions.PLAYER_TWO, card_to_place, chosen_slot)

func attack_with_random_card_on_board():
	var chosen_slot = available_attack_slots[randi_range(0, available_attack_slots.size() - 1)]
	var chosen_card = chosen_slot.card_in_slot
	game_manager.request_attack_with_card_on_board(Definitions.PLAYER_TWO, chosen_card)
	
func choose_defense():
	refresh_slots()

	var blocking_card: Card3D = null
	var retaliation_blocker: Card3D = null
	for slot in available_combat_slots:
		var card := slot.card_in_slot
		if blocking_card == null or card.block > blocking_card.block:
			blocking_card = card
		if Definitions.SpecialEffects.RETALIATION in card.special_effects:
			if retaliation_blocker == null or card.block > retaliation_blocker.block:
				retaliation_blocker = card

	game_manager.request_defense_with_card(Definitions.PLAYER_TWO, retaliation_blocker if retaliation_blocker != null else blocking_card)


func end_turn():
	game_manager.request_end_turn(hand.get_size())

func begin_discarding(max_hand_size: int) -> void:
	if discard_in_progress:
		return
	discard_in_progress = true
	while hand.get_size() > max_hand_size:
		var card = hand.hand[randi_range(0, hand.get_size() - 1)]
		await hand.discard_card(card)
	discard_in_progress = false
	end_turn()

func update_state(allow_actions: bool, allow_defense: bool) -> void:
	# Store permissions only. The future AI decides which request to submit.
	can_take_actions = allow_actions
	can_choose_defense = allow_defense
	
	
func refresh_slots() -> void:
	filled_slots.clear()
	empty_slots.clear()
	available_combat_slots.clear()
	available_attack_slots.clear()
	available_placement_slots.clear()

	for slot in card_slots:
		if slot.card_in_slot == null:
			empty_slots.append(slot)
			if slot.time_stopped == 0:
				available_placement_slots.append(slot)
		else:
			filled_slots.append(slot)
			if slot.time_stopped == 0:
				available_combat_slots.append(slot)
				if slot.card_in_slot.falter_turns_remaining == 0:
					available_attack_slots.append(slot)
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
