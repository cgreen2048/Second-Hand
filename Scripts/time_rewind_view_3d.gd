class_name TimeRewindView3D
extends MarginContainer

signal rewind_requested(player_number: int, slot_index: int, actions_ago: int)
signal card_hovered(card: Card3D)
signal card_unhovered(card: Card3D)

const PREVIEW_RENDER_SCALE := 3
const TOOLTIP_DELAY := 0.25

@onready var board_preview: TextureRect = $VBoxContainer/BoardRow/BoardPreview
@onready var board_viewport: SubViewport = board_preview.get_node("BoardViewport")
@onready var preview_camera: Camera3D = board_viewport.get_node("Camera3D")
@onready var history_position_label : Label = $VBoxContainer/HistoryPosition
@onready var backward_button : TextureButton = $VBoxContainer/BoardRow/BackwardWrapper/BackwardInTime
@onready var forward_button : TextureButton = $VBoxContainer/BoardRow/ForwardWrapper/ForwardInTime
@onready var rewind_time_button : Button = $VBoxContainer/Buttons/RewindTime
@onready var cancel_button : Button = $VBoxContainer/Buttons/Cancel

var board_history: BoardHistory3D
var current_snapshot : int
var selected_slot : CardSlot3D
var hovered_card: Card3D
var hover_elapsed := 0.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	board_preview.texture = board_viewport.get_texture()
	board_preview.resized.connect(_resize_preview)
	board_preview.gui_input.connect(_on_preview_gui_input)
	_resize_preview()
	backward_button.pressed.connect(_on_backward_button_pressed)
	forward_button.pressed.connect(_on_forward_button_pressed)
	rewind_time_button.pressed.connect(_on_rewind_time_button_pressed)
	cancel_button.pressed.connect(_on_cancel_button_pressed)

func _on_preview_gui_input(event: InputEvent) -> void:
	if board_history == null or board_history.past_board_states.is_empty():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var slot := _get_slot_at_preview_position(event.position)
		if slot != null:
			select_card_slot(slot)


func show_history(history: BoardHistory3D) -> void:
	board_history = history
	if board_history.past_board_states.is_empty():
		return

	var preview_board := board_history.current_history_board
	if preview_board.get_parent() == null:
		board_viewport.add_child(preview_board)

	_fit_preview_camera()

	show_snapshot(1)
	if board_history.get_size() > 1:
		backward_button.show()

func show_snapshot(actions_ago: int) -> void:
	if actions_ago < 1 or actions_ago > board_history.past_board_states.size():
		return
	_clear_hover()
	_on_cancel_button_pressed()

	board_history.reconstruct_whole_board_from_history(actions_ago)
	current_snapshot = actions_ago
	history_position_label.text = "1 action ago" if actions_ago == 1 else "%d actions ago" % [actions_ago]

func _get_slot_at_preview_position(preview_position: Vector2) -> CardSlot3D:
	var screen_position := preview_position / board_preview.size * Vector2(board_viewport.size)
	var origin := preview_camera.project_ray_origin(screen_position)
	var direction := preview_camera.project_ray_normal(screen_position)
	var query := PhysicsRayQueryParameters3D.create(
		origin, origin + direction * preview_camera.far, Definitions.COLLISION_MASK_CARD_SLOT
	)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit := board_viewport.find_world_3d().direct_space_state.intersect_ray(query)
	return hit.get("collider") as CardSlot3D


func select_card_slot(card_slot : CardSlot3D) -> void:
	if card_slot.rewind_actions_remaining > 0:
		return
	if selected_slot != null:
		selected_slot.scale = Vector3.ONE
	selected_slot = card_slot
	rewind_time_button.show()
	rewind_time_button.text = "Rewind Time" # add cost
	cancel_button.show()

	card_slot.set_blocking_marker(false)
	card_slot.set_time_action_marker(true)
	card_slot.scale = Vector3.ONE * 1.1

func _resize_preview() -> void:
	board_viewport.size = Vector2i((board_preview.size * PREVIEW_RENDER_SCALE).round()).max(Vector2i(2, 2))
	_fit_preview_camera()


func _fit_preview_camera() -> void:
	var aspect := float(board_viewport.size.x) / maxf(1.0, board_viewport.size.y)
	preview_camera.size = maxf(1.6, 2.4 / maxf(aspect, 0.01))


func _on_backward_button_pressed():
	var history_size = board_history.get_size()
	if current_snapshot == history_size:
		return

	show_snapshot(current_snapshot + 1)

	if current_snapshot == history_size:
		backward_button.hide()
	forward_button.show()

func _on_forward_button_pressed():
	if current_snapshot == 1:
		return
	show_snapshot(current_snapshot - 1)

	if current_snapshot == 1:
		forward_button.hide()
	backward_button.show()

func _on_rewind_time_button_pressed() -> void:
	var preview_board := board_history.current_history_board
	var player_number := Definitions.PLAYER_ONE
	player_number = Definitions.PLAYER_ONE if selected_slot in preview_board.p1_card_slots else Definitions.PLAYER_TWO
	rewind_requested.emit(player_number, selected_slot.index, current_snapshot)

	selected_slot.scale = Vector3.ONE
	selected_slot = null

func _on_cancel_button_pressed() -> void:
	if  selected_slot != null:
		selected_slot.scale = Vector3.ONE
	selected_slot = null
	rewind_time_button.hide()
	cancel_button.hide()

func _exit_tree() -> void:
	_clear_hover()
	if not is_instance_valid(board_history):
		return

	var preview_board := board_history.current_history_board
	if is_instance_valid(preview_board):
		if preview_board.get_parent() == board_viewport:
			board_viewport.remove_child(preview_board)


func _clear_hover() -> void:
	if is_instance_valid(hovered_card):
		card_unhovered.emit(hovered_card)
	hovered_card = null
	hover_elapsed = 0.0


func _process(delta: float) -> void:
	if current_snapshot == 0 or get_viewport().gui_get_hovered_control() != board_preview:
		_clear_hover()
		return

	var slot := _get_slot_at_preview_position(board_preview.get_local_mouse_position())
	var card: Card3D = slot.card_in_slot if slot != null else null
	if card != hovered_card:
		_clear_hover()
		hovered_card = card
	if card == null or hover_elapsed >= TOOLTIP_DELAY:
		return

	hover_elapsed += delta
	if hover_elapsed >= TOOLTIP_DELAY:
		card_hovered.emit(card)
