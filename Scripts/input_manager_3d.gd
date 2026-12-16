class_name InputManager3D
extends Node3D

@export var game_manager : GameManager3D

signal card_selection_changed(has_selection: bool)
signal discard_selection_changed(has_selection: bool)

const DRAG_THRESHOLD = 4.0
const TOOLTIP_DELAY := 0.25

enum ActionMode {
	NONE,
	CARD_PLACEMENT,
	ATTACK,
	BLOCK,
	TIME_ACTION_MENU,
	TEMPORAL_COLLAPSE_CONFIRMATION,
	TIME_STOP,
	TIME_REWIND_MENU,
	DISCARD,
	LOCKED
}

@onready var hand : Hand3D = $"../Hand"
var pressed_element : InteractiveElement3D
var pressed_time_stop_slot: CardSlot3D = null
var press_position : Vector2
var is_dragging : bool = false
var hovered_card : Card3D = null
var hover_elapsed := 0.0
var tooltip_shown := false
var selected_card : Card3D = null

var action_stack : Array[ActionMode] = []
var action_mode : ActionMode = ActionMode.LOCKED
var discard_hand_limit: int = 4
var discard_in_progress: bool = false
var board_cursor_shape := Input.CURSOR_ARROW


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Input.set_custom_mouse_cursor(preload("res://Textures/Cursors/cursor_grab_open.png"), Input.CURSOR_DRAG, Vector2(16, 17))
	Input.set_custom_mouse_cursor(preload("res://Textures/Cursors/cursor_grab_closed.png"), Input.CURSOR_CAN_DROP, Vector2(16, 17))


func _unhandled_input(event):
	if game_manager.is_world_input_blocked():
		if pressed_element is Card3D:
			pressed_element.animate_to_position(pressed_element.stored_position)
		pressed_element = null
		pressed_time_stop_slot = null
		return
	if action_mode in [ActionMode.TIME_ACTION_MENU, ActionMode.TEMPORAL_COLLAPSE_CONFIRMATION]:
		return
	if action_mode == ActionMode.TIME_STOP:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				pressed_time_stop_slot = raycast_check_for_element(Definitions.COLLISION_MASK_CARD_SLOT) as CardSlot3D
			else:
				var released_slot = raycast_check_for_element(Definitions.COLLISION_MASK_CARD_SLOT) as CardSlot3D
				var chosen_slot = pressed_time_stop_slot
				pressed_time_stop_slot = null

				if chosen_slot != null and chosen_slot == released_slot:
					game_manager.request_time_stop(chosen_slot)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressed_element = raycast_check_for_element(Definitions.COLLISION_MASK_INTERACTIVE) as InteractiveElement3D
			if action_mode == ActionMode.LOCKED and not can_inspect_card_collection(pressed_element):
				pressed_element = null
				return
			if pressed_element is Card3D:
				game_manager.request_hide_card_tooltip(pressed_element)
				hover_elapsed = 0.0
				tooltip_shown = true
		else:
			if is_instance_valid(pressed_element):
				var released_over = raycast_check_for_element(Definitions.COLLISION_MASK_INTERACTIVE)
				if pressed_element == released_over:
					if can_inspect_card_collection(pressed_element) or (not pressed_element is Card3D and action_mode == ActionMode.NONE):
						pressed_element.handle_interaction(event)
					match action_mode:
						ActionMode.NONE:
							if pressed_element is Card3D:
								begin_card_placement(pressed_element)
						ActionMode.CARD_PLACEMENT:
							if pressed_element is CardSlot3D:
								var target_slot := pressed_element as CardSlot3D
								pressed_element = null
								if await game_manager.request_card_placement(Definitions.PLAYER_ONE, selected_card, target_slot):
									selected_card = null
								return
						ActionMode.ATTACK:
							if pressed_element is Card3D:
								attack_with_card_on_board(pressed_element)
							elif pressed_element is CardSlot3D and pressed_element.card_in_slot != null:
								attack_with_card_on_board(pressed_element.card_in_slot)
						ActionMode.BLOCK:
							if pressed_element is Card3D:
								defend_with_card(pressed_element)
							elif pressed_element is CardSlot3D and pressed_element.card_in_slot != null:
								defend_with_card(pressed_element.card_in_slot)
						ActionMode.DISCARD:
							if pressed_element is Card3D:
								select_discard_card(pressed_element)

			pressed_element = null
	#elif is_instance_valid(pressed_element) and event is InputEventMouseMotion:
		#if not is_dragging and action_mode == ActionMode.NONE and is_draggable_hand_card(pressed_element):
			#if event.position.distance_to(press_position) >= DRAG_THRESHOLD:
				#is_dragging = true
#
		#if is_dragging:
			#var mouse_pos = get_global_mouse_position()
			#pressed_element.global_position = Vector2(clamp(mouse_pos.x, 0, screen_size.x), clamp(mouse_pos.y, 0, screen_size.y))


#func check_for_card_slot():
	## Called on release of a dragged Card; mouse cleanup stays in _input().
	#var card_to_place: Card3D = pressed_element as Card3D
	#var card_slot_found = raycast_check_for_element(Definitions.COLLISION_MASK_CARD_SLOT)
	#if card_slot_found is CardSlot3D:
		#var success = game_manager.request_card_placement(Definitions.PLAYER_ONE, card_to_place, card_slot_found)
		#if success:
			#hand.remove_card_from_hand(card_to_place)
		#else:
			#card_to_place.animate_to_position(card_to_place.stored_position)
	#else:
		#card_to_place.animate_to_position(card_to_place.stored_position)

func update_action_mode(action : ActionMode):
	action_mode = action
	action_stack.append(action_mode)
	game_manager.sync_action_selection(action_mode)

func begin_card_placement(card: Card3D):
	if action_mode != ActionMode.NONE or card not in hand.hand or card in hand.drawing_cards:
		return
	if await game_manager.request_to_begin_card_placement(card):
		selected_card = card
		update_action_mode(ActionMode.CARD_PLACEMENT)
	
func begin_attack():
	if action_mode != ActionMode.NONE:
		return
	if not await game_manager.request_to_begin_attack():
		return
	update_action_mode(ActionMode.ATTACK)

func attack_with_card_on_board(attacking_card: Card3D):
	# translate to signals eventually so input manager doesn't know what game manager does
	game_manager.request_attack_with_card_on_board(Definitions.PLAYER_ONE, attacking_card)
	# display error if false

func choose_defense():
	update_action_mode(ActionMode.BLOCK)

func defend_with_card(blocking_card: Card3D):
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
	if await game_manager.request_to_begin_time_stop():
		update_action_mode(ActionMode.TIME_STOP)

func begin_time_rewind():
	if action_mode != ActionMode.TIME_ACTION_MENU:
		return
	if game_manager.request_to_begin_time_rewind():
		update_action_mode(ActionMode.TIME_REWIND_MENU)

func confirm_time_rewind(player_number: int, slot_index: int, actions_ago: int) -> bool:
	if action_mode != ActionMode.TIME_REWIND_MENU:
		return false
	return await game_manager.request_time_rewind(player_number, slot_index, actions_ago)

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


func select_discard_card(card: Card3D) -> void:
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
		update_hovered_card(null)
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
	if action_stack.is_empty() or action_mode not in [ActionMode.CARD_PLACEMENT, ActionMode.ATTACK, ActionMode.TIME_STOP, ActionMode.TIME_ACTION_MENU, ActionMode.TEMPORAL_COLLAPSE_CONFIRMATION, ActionMode.TIME_REWIND_MENU]:
		return
	if game_manager.placement_view_moving:
		return
	if action_mode == ActionMode.CARD_PLACEMENT:
		await game_manager.return_card_to_hand(selected_card)
		selected_card = null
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

func update_card_highlight(card: Card3D) -> void:
	if card == selected_card:
		card.scale = Vector3.ONE * 1.12
	elif card == hovered_card:
		card.scale = Vector3.ONE * 1.05
		if card.card_slot == null:
			card.global_position.y = hand.global_position.y + 0.025
	else:
		card.scale = Vector3.ONE
		if card.card_slot == null:
			card.global_position.y = hand.global_position.y


func _on_card_selected(card: Card3D) -> void:
	var previous = selected_card
	selected_card = card

	if is_instance_valid(previous):
		update_card_highlight(previous)

	update_card_highlight(card)


func update_hovered_card(card: Card3D) -> void:
	if is_instance_valid(hovered_card) and hovered_card == card:
		return
	var previous := hovered_card
	hovered_card = card
	hover_elapsed = 0.0
	tooltip_shown = false

	if is_instance_valid(previous):
		game_manager.request_hide_card_tooltip(previous)
		update_card_highlight(previous)

	if card != null:
		update_card_highlight(card)


func raycast_check_for_element(
	collision_mask: int = Definitions.COLLISION_MASK_CARD | Definitions.COLLISION_MASK_CARD_SLOT
) -> CollisionObject3D:
	var viewport := get_viewport()
	var camera := viewport.get_camera_3d()
	if camera == null:
		return null

	var mouse_position := viewport.get_mouse_position()
	# Trace the line that renders this pixel, using the camera's projection.
	var ray_start := camera.project_position(mouse_position, camera.near)
	var ray_end := camera.project_position(mouse_position, camera.far)
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end, collision_mask)
	query.collide_with_areas = true
	query.collide_with_bodies = false

	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.get("collider") as CollisionObject3D


func get_board_cursor_shape() -> Input.CursorShape:
	if action_mode == ActionMode.TIME_STOP:
		var slot := raycast_check_for_element(Definitions.COLLISION_MASK_CARD_SLOT) as CardSlot3D
		if slot != null and slot.card_in_slot == null and slot.time_stopped <= 0:
			return Input.CURSOR_POINTING_HAND
		return Input.CURSOR_ARROW
	if action_mode not in [ActionMode.NONE, ActionMode.LOCKED]:
		return Input.CURSOR_ARROW

	var target = raycast_check_for_element(Definitions.COLLISION_MASK_INTERACTIVE)
	if can_inspect_card_collection(target):
		return Input.CURSOR_POINTING_HAND
	return Input.CURSOR_ARROW


func can_inspect_card_collection(target) -> bool:
	return (action_mode in [ActionMode.NONE, ActionMode.LOCKED] 
	and (target is Deck3D or target is CardPile3D)
	and target.owner_player == Definitions.PLAYER_ONE)


func update_board_cursor(shape: Input.CursorShape) -> void:
	if board_cursor_shape != shape:
		board_cursor_shape = shape
		Input.set_default_cursor_shape(shape)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if game_manager.is_world_input_blocked():
		update_hovered_card(null)
		update_board_cursor(Input.CURSOR_ARROW)
		return
	update_board_cursor(get_board_cursor_shape())
	if is_instance_valid(pressed_element) or get_viewport().gui_get_hovered_control() != null:
		update_hovered_card(null)
		return

	var card := raycast_check_for_element(Definitions.COLLISION_MASK_CARD) as Card3D
	if card != null and card not in hand.hand and (card.card_slot == null or card.card_slot.card_in_slot != card):
		card = null
	update_hovered_card(card)
	if card == null or tooltip_shown:
		return

	hover_elapsed += delta
	if hover_elapsed >= TOOLTIP_DELAY:
		game_manager.request_show_card_tooltip(card)
		tooltip_shown = true


func _exit_tree() -> void:
	update_board_cursor(Input.CURSOR_ARROW)
