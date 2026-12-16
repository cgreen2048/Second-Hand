class_name InputManager
extends Node2D

@export var game_manager : GameManager

signal discard_selection_changed(has_selection: bool)

const DRAG_THRESHOLD = 4.0
const TOOLTIP_DELAY := 0.25

enum ActionMode {
	NONE,
	ATTACK,
	BLOCK,
	LOCKED,
	DISCARD,
	TIME_ACTION_MENU,
	TEMPORAL_COLLAPSE_CONFIRMATION,
	TIME_STOP,
	TIME_REWIND_MENU
}

@onready var hand : Hand = $"../Hand"
var screen_size : Vector2
var pressed_element : InteractiveElement
var pressed_time_stop_slot: CardSlot = null
var press_position : Vector2
var is_dragging : bool = false
var hovered_card : Card = null
var hover_elapsed := 0.0
var tooltip_shown := false
var selected_card : Card = null

var action_stack : Array[ActionMode] = []
var action_mode : ActionMode = ActionMode.LOCKED
var discard_hand_limit: int = 4
var discard_in_progress: bool = false
var board_cursor_shape := Input.CURSOR_ARROW


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	screen_size = get_viewport_rect().size
	Input.set_custom_mouse_cursor(preload("res://Textures/Cursors/cursor_grab_open.png"), Input.CURSOR_DRAG, Vector2(16, 17))
	Input.set_custom_mouse_cursor(preload("res://Textures/Cursors/cursor_grab_closed.png"), Input.CURSOR_CAN_DROP, Vector2(16, 17))


func _input(event):
	if game_manager.is_world_input_blocked():
		if is_dragging and pressed_element is Card:
			pressed_element.animate_to_position(pressed_element.stored_position)
		pressed_element = null
		pressed_time_stop_slot = null
		is_dragging = false
		return
	if action_mode in [ActionMode.TIME_ACTION_MENU, ActionMode.TEMPORAL_COLLAPSE_CONFIRMATION]:
		return
	if action_mode == ActionMode.TIME_STOP:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				pressed_time_stop_slot = raycast_check_for_element(Definitions.COLLISION_MASK_CARD_SLOT) as CardSlot
			else:
				var released_slot = raycast_check_for_element(Definitions.COLLISION_MASK_CARD_SLOT) as CardSlot
				var chosen_slot = pressed_time_stop_slot
				pressed_time_stop_slot = null

				if chosen_slot != null and chosen_slot == released_slot:
					game_manager.request_time_stop(chosen_slot)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressed_element = raycast_check_for_element(Definitions.COLLISION_MASK_INTERACTIVE) as InteractiveElement
			if action_mode == ActionMode.LOCKED and not can_inspect_card_collection(pressed_element):
				pressed_element = null
				return
			if pressed_element is Card:
				game_manager.request_hide_card_tooltip(pressed_element)
				hover_elapsed = 0.0
				tooltip_shown = true

			press_position = event.position
			is_dragging = false
		else:
			if is_instance_valid(pressed_element):
				if is_dragging and pressed_element is Card:
					if pressed_element.card_slot == null:
						check_for_card_slot()
					else:
						pressed_element.animate_to_position(pressed_element.stored_position)
				else:
					var released_over = raycast_check_for_element(Definitions.COLLISION_MASK_INTERACTIVE)
					if pressed_element == released_over:
						if can_inspect_card_collection(pressed_element) or (not pressed_element is Card and action_mode == ActionMode.NONE):
							pressed_element.handle_interaction(event)
						match action_mode:
							ActionMode.ATTACK:
								if pressed_element is Card:
									attack_with_card_on_board(pressed_element)
							ActionMode.BLOCK:
								if pressed_element is Card:
									defend_with_card(pressed_element)
							ActionMode.DISCARD:
								if pressed_element is Card:
									select_discard_card(pressed_element)

			pressed_element = null
			is_dragging = false
	elif is_instance_valid(pressed_element) and event is InputEventMouseMotion:
		if not is_dragging and action_mode == ActionMode.NONE and is_draggable_hand_card(pressed_element):
			if event.position.distance_to(press_position) >= DRAG_THRESHOLD:
				is_dragging = true

		if is_dragging:
			var mouse_pos = get_global_mouse_position()
			pressed_element.global_position = Vector2(clamp(mouse_pos.x, 0, screen_size.x), clamp(mouse_pos.y, 0, screen_size.y))


func check_for_card_slot():
	# Called on release of a dragged Card; mouse cleanup stays in _input().
	var card_to_place: Card = pressed_element as Card
	var card_slot_found = raycast_check_for_element(Definitions.COLLISION_MASK_CARD_SLOT)
	if card_slot_found is CardSlot:
		var success = game_manager.request_card_placement(Definitions.PLAYER_ONE, card_to_place, card_slot_found)
		if success:
			hand.remove_card_from_hand(card_to_place)
		else:
			card_to_place.animate_to_position(card_to_place.stored_position)
	else:
		card_to_place.animate_to_position(card_to_place.stored_position)

func update_action_mode(action : ActionMode):
	action_mode = action
	action_stack.append(action_mode)
	game_manager.sync_action_selection(action_mode)
	
func begin_attack():
	if action_mode != ActionMode.NONE:
		return
	if not game_manager.request_to_begin_attack():
		return
	update_action_mode(ActionMode.ATTACK)

func attack_with_card_on_board(attacking_card: Card):
	# translate to signals eventually so input manager doesn't know what game manager does
	game_manager.request_attack_with_card_on_board(Definitions.PLAYER_ONE, attacking_card)
	# display error if false

func choose_defense():
	update_action_mode(ActionMode.BLOCK)

func defend_with_card(blocking_card: Card):
	game_manager.request_defense_with_card(Definitions.PLAYER_ONE, blocking_card)

func begin_time_action():
	# At zero actions the controller is locked, but Borrowed Time may restore one.
	if action_mode not in [ActionMode.NONE, ActionMode.LOCKED]:
		return
	if game_manager.request_to_begin_time_action():
		update_action_mode(ActionMode.TIME_ACTION_MENU)

func begin_temporal_collapse() -> void:
	if action_mode != ActionMode.TIME_ACTION_MENU:
		return
	if game_manager.request_to_begin_temporal_collapse():
		update_action_mode(ActionMode.TEMPORAL_COLLAPSE_CONFIRMATION)


func confirm_temporal_collapse() -> void:
	if action_mode != ActionMode.TEMPORAL_COLLAPSE_CONFIRMATION:
		return
	game_manager.request_temporal_collapse(Definitions.PLAYER_ONE)

func begin_borrowed_time() -> void:
	game_manager.request_borrowed_time(Definitions.PLAYER_ONE)

func begin_time_stop():
	if action_mode != ActionMode.TIME_ACTION_MENU:
		return
	if game_manager.request_to_begin_time_stop():
		update_action_mode(ActionMode.TIME_STOP)

func begin_time_rewind():
	if action_mode != ActionMode.TIME_ACTION_MENU:
		return
	if game_manager.request_to_begin_time_rewind():
		update_action_mode(ActionMode.TIME_REWIND_MENU)

func confirm_time_rewind(player_number: int, slot_index: int, actions_ago: int) -> bool:
	if action_mode != ActionMode.TIME_REWIND_MENU:
		return false
	return game_manager.request_time_rewind(player_number, slot_index, actions_ago)

func return_to_time_action_menu() -> void:
	if action_mode in [ActionMode.TEMPORAL_COLLAPSE_CONFIRMATION,ActionMode.TIME_REWIND_MENU]:
		cancel_action()

func close_time_action_menu() -> void:
	if action_mode in [ActionMode.TEMPORAL_COLLAPSE_CONFIRMATION,ActionMode.TIME_REWIND_MENU]:
		action_stack.pop_back()
		action_mode = ActionMode.TIME_ACTION_MENU
	if action_mode == ActionMode.TIME_ACTION_MENU:
		cancel_action()


func end_turn():
	if discard_in_progress or game_manager.active_player != Definitions.PLAYER_ONE:
		return
	game_manager.request_end_turn(hand.get_size())


func begin_discarding(max_hand_size: int) -> void:
	discard_hand_limit = max_hand_size
	clear_selected_card()
	action_mode = ActionMode.DISCARD


func select_discard_card(card: Card) -> void:
	if action_mode != ActionMode.DISCARD or card not in hand.hand:
		return
	_on_card_selected(card)
	discard_selection_changed.emit(true)


func discard_selected_card() -> void:
	if action_mode != ActionMode.DISCARD or discard_in_progress:
		return
	if selected_card not in hand.hand or hand.get_size() <= discard_hand_limit:
		return

	var card_to_discard = selected_card
	discard_in_progress = true
	action_mode = ActionMode.LOCKED
	if hovered_card == card_to_discard:
		hovered_card = null
	clear_selected_card()
	await hand.discard_card(card_to_discard)
	discard_in_progress = false
	end_turn()


func clear_selected_card() -> void:
	var previous = selected_card
	selected_card = null
	if is_instance_valid(previous):
		update_card_highlight(previous)
	discard_selection_changed.emit(false)


func cancel_action():
	if action_stack.is_empty() or action_mode not in [ActionMode.ATTACK, ActionMode.TIME_STOP, ActionMode.TIME_ACTION_MENU, ActionMode.TEMPORAL_COLLAPSE_CONFIRMATION, ActionMode.TIME_REWIND_MENU]:
		return
	action_stack.pop_back()

	if action_stack.is_empty():
		action_mode = ActionMode.NONE if game_manager.actions_remaining > 0 else ActionMode.LOCKED
	else:
		action_mode = action_stack.back()

	game_manager.cancel_action(action_mode)

func update_state(allow_actions: bool, allow_defense: bool) -> void:
	# Called at game transitions, not during an ongoing card selection.
	action_stack.clear()

	if allow_defense:
		action_mode = ActionMode.BLOCK
	elif allow_actions:
		action_mode = ActionMode.NONE
	else:
		action_mode = ActionMode.LOCKED

func register_card(card: Card) -> void:
	card.connect("select_card", _on_card_selected)
	register_card_hover(card)


func register_card_hover(card: Card) -> void:
	if not card.hovered.is_connected(_on_hovered_over_card):
		card.hovered.connect(_on_hovered_over_card)

	if not card.stop_hover.is_connected(_on_stop_hover_over_card):
		card.stop_hover.connect(_on_stop_hover_over_card)

func update_card_highlight(card: Card) -> void:
	if card == selected_card:
		card.scale = Vector2.ONE * 1.12
		card.z_index = 3
	elif card == hovered_card:
		card.scale = Vector2.ONE * 1.05
		card.z_index = 2
	else:
		card.scale = Vector2.ONE
		card.z_index = 1


func _on_card_selected(card: Card) -> void:
	var previous = selected_card
	selected_card = card

	if is_instance_valid(previous):
		update_card_highlight(previous)

	update_card_highlight(card)


func _on_hovered_over_card(card: Card) -> void:
	if hovered_card != card:
		if is_instance_valid(hovered_card):
			game_manager.request_hide_card_tooltip(hovered_card)

		hover_elapsed = 0.0
		tooltip_shown = false
	var previous = hovered_card
	hovered_card = card

	if is_instance_valid(previous):
		update_card_highlight(previous)

	update_card_highlight(card)


func _on_stop_hover_over_card(card: Card) -> void:
	if hovered_card == card:
		game_manager.request_hide_card_tooltip(card)
		hovered_card = null
		hover_elapsed = 0.0
		tooltip_shown = false

	update_card_highlight(card)


func raycast_check_for_element(collision_mask: int = Definitions.COLLISION_MASK_CARD | Definitions.COLLISION_MASK_CARD_SLOT):
	var space_state = get_world_2d().direct_space_state
	var parameters = PhysicsPointQueryParameters2D.new()
	parameters.position = get_global_mouse_position()
	parameters.collide_with_areas = true
	parameters.collision_mask = collision_mask
	var result = space_state.intersect_point(parameters)
	if result.size() > 0:
		return result[0].collider
	return null

func get_board_cursor_shape() -> Input.CursorShape:
	if is_dragging and is_instance_valid(pressed_element) and is_draggable_hand_card(pressed_element):
		return Input.CURSOR_CAN_DROP
	if action_mode == ActionMode.TIME_STOP:
		var slot := raycast_check_for_element(Definitions.COLLISION_MASK_CARD_SLOT) as CardSlot
		if slot != null and slot.card_in_slot == null and slot.time_stopped <= 0:
			return Input.CURSOR_POINTING_HAND
		return Input.CURSOR_ARROW
	if action_mode not in [ActionMode.NONE, ActionMode.LOCKED]:
		return Input.CURSOR_ARROW

	var target = raycast_check_for_element(Definitions.COLLISION_MASK_INTERACTIVE)
	if can_inspect_card_collection(target):
		return Input.CURSOR_POINTING_HAND
	if action_mode == ActionMode.LOCKED:
		return Input.CURSOR_ARROW
	if is_draggable_hand_card(target):
		return Input.CURSOR_DRAG
	if target is DiscardPile or target is Graveyard:
		if target.owner_player == Definitions.PLAYER_ONE:
			return Input.CURSOR_POINTING_HAND
	return Input.CURSOR_ARROW


func can_inspect_card_collection(target) -> bool:
	return (action_mode in [ActionMode.NONE, ActionMode.LOCKED] 
	and (target is Deck or target is Graveyard or target is DiscardPile)
	and target.owner_player == Definitions.PLAYER_ONE)
	


func is_draggable_hand_card(target) -> bool:
	return target is Card and target.get_parent() == hand and target in hand.hand


func update_board_cursor(shape: Input.CursorShape) -> void:
	if board_cursor_shape != shape:
		board_cursor_shape = shape
		Input.set_default_cursor_shape(shape)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if game_manager.is_world_input_blocked():
		update_board_cursor(Input.CURSOR_ARROW)
		return
	update_board_cursor(get_board_cursor_shape())
	if is_instance_valid(hovered_card) and not tooltip_shown:
		hover_elapsed += delta

	if hover_elapsed >= TOOLTIP_DELAY:
		game_manager.request_show_card_tooltip(hovered_card)
		tooltip_shown = true


func _exit_tree() -> void:
	update_board_cursor(Input.CURSOR_ARROW)
