class_name HUD
extends CanvasLayer

@export var input_manager : InputManager3D

@onready var main_hud: Control = $Control/MainHUD
@onready var player_hp: Label = $Control/MainHUD/PlayerHP/PlayerHPLabel
@onready var opponent_hp: Label = $Control/MainHUD/OpponentHP/OpponentHPLabel
@onready var player_turn: Label = $Control/MainHUD/PlayerTurn
@onready var actions_remaining: Label = $Control/MainHUD/ActionsRemaining
@onready var player_turn_ui: HBoxContainer = $Control/MainHUD/PlayerTurnUIHBox
@onready var defending_ui: HBoxContainer = $Control/MainHUD/DefendingUIHBox
@onready var piercing_damage_label: RichTextLabel = $Control/MainHUD/PiercingDamage

@onready var attack_button: Button = $Control/MainHUD/PlayerTurnUIHBox/AttackButton
@onready var time_action_button: Button = $Control/MainHUD/PlayerTurnUIHBox/TimeActionButton
@onready var time_clock_containers: Dictionary = {
	Definitions.PLAYER_ONE: $Control/MainHUD/PlayerTimeClocls,
	Definitions.PLAYER_TWO: $Control/MainHUD/OpponentTimeClocks
}

@onready var end_turn_button: Button = $Control/MainHUD/PlayerTurnUIHBox/EndTurnButton
@onready var cancel_button: Button = $Control/MainHUD/CancelActionUIHbox/CancelButton
@onready var no_block_button: Button = $Control/MainHUD/DefendingUIHBox/NoBlockButton
@onready var discard_ui: VBoxContainer = $Control/MainHUD/DiscardUI
@onready var discard_prompt: Label = $Control/MainHUD/DiscardUI/DiscardPrompt
@onready var discard_button: Button = $Control/MainHUD/DiscardUI/DiscardButton

@onready var menu_button: TextureButton = $Control/MainHUD/OpenMenu
@onready var menu_overlay: MenuOverlay = $Control/MainHUD/MenuOverlay

@onready var card_tooltip: PanelContainer = $Control/MainHUD/CardTooltip
@onready var tooltip_name: Label = $Control/MainHUD/CardTooltip/VBoxContainer/CardName
@onready var tooltip_description: RichTextLabel = $Control/MainHUD/CardTooltip/VBoxContainer/CardDescription

@onready var attacker_status : Label = $Control/MainHUD/AttackerStatus
@onready var defender_status : Label = $Control/MainHUD/DefenderStatus

@onready var action_taken_flash : ColorRect = $Control/MainHUD/ActionTakenFlash
@onready var stasis : ColorRect = $Control/Stasis
@onready var stasis_result: CenterContainer = $Control/Stasis/Result
@onready var stasis_restart_button: Button = $Control/Stasis/Result/Options/RestartGame
@onready var stasis_main_menu_button: Button = $Control/Stasis/Result/Options/MainMenu

enum TimeAction {
	TEMPORAL_COLLAPSE,
	BORROWED_TIME
}

enum Actions {
	BORROWED_TIME_START,
	BORROWED_TIME_END,
	TEMPORAL_COLLAPSE,
	PLAYER_DAMAGE
}

const ACTION_FLASH_DURATION := 0.5
const ACTION_FLASH_COLORS := {
	Actions.BORROWED_TIME_START: Color("#4EA84729"),
	Actions.BORROWED_TIME_END: Color("#A96A482E"),
	Actions.TEMPORAL_COLLAPSE: Color("#C478363D"),
	Actions.PLAYER_DAMAGE: Color("#A63D3D33"),
}

var can_use_time_stop := false
var can_use_borrowed_time := false
var can_use_temporal_collapse := false
var can_use_time_rewind := false

var tooltip_card : Node = null
var starting_actions : int = 0
var previous_actions_remaining : int = 0
var previous_player_hp : int = 24
var previous_opponent_hp : int = 24
var actions_remaining_tween : Tween
var player_hp_tween : Tween
var opponent_hp_tween : Tween
var action_flash_tween : Tween
var rewind_history : BoardHistory3D
var _settings_paused_match := false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	stasis_restart_button.pressed.connect(get_tree().reload_current_scene)
	stasis_main_menu_button.pressed.connect(_on_main_menu_requested)
	hide_discard_controls()
	defending_ui.hide()
	cancel_button.visible = false
	player_turn.text = "Player's Turn"
	actions_remaining.text = "Actions Remaining: " + str(starting_actions)
	attack_button.pressed.connect(on_attack_button_pressed)
	time_action_button.pressed.connect(input_manager.begin_time_action)
	no_block_button.pressed.connect(on_no_block_button_pressed)
	end_turn_button.pressed.connect(on_end_turn_button_pressed)
	cancel_button.pressed.connect(on_cancel_button_pressed)
	discard_button.pressed.connect(input_manager.discard_selected_card)
	input_manager.discard_selection_changed.connect(set_discard_selection)
	menu_button.pressed.connect(on_menu_button_pressed)
	menu_overlay.menu_scenes = menu_overlay.menu_scenes.duplicate()
	menu_overlay.menu_scenes[&"time_rewind"] = preload("res://Scenes/time_rewind_view_3d.tscn")
	menu_overlay.view_changed.connect(_on_menu_view_changed)
	menu_overlay.exited.connect(_on_menu_exited)
	for participant in [get_parent().get_node("Player"), get_parent().get_node("Opponent")]:
		for pile_name in ["Deck", "Graveyard", "DiscardPile"]:
			participant.get_node(pile_name).view_requested.connect(_on_card_collection_requested)

	pass # Replace with function body.

# input manager begins, asks game manager if possible, game manager highlights cards, input manager requests attack with selected card
func on_attack_button_pressed() -> void:
	input_manager.begin_attack() # this should now call the game manager to try to attack

func on_block_button_pressed() -> void:
	input_manager.begin_defense()

func on_no_block_button_pressed() -> void:
	input_manager.defend_with_card(null)

func on_end_turn_button_pressed():
	input_manager.end_turn()

func on_cancel_button_pressed():
	input_manager.cancel_action()

func on_menu_button_pressed() -> void:
	if menu_overlay.open_menu(&"game_menu") and not get_tree().paused:
		_settings_paused_match = true
		get_tree().paused = true


func _on_card_collection_requested(collection_name: String, cards: Array[String]) -> void:
	if menu_overlay.visible:
		return
	menu_overlay.open_menu(&"card_collection_view")
	var view := menu_overlay.current_view as CardCollectionView
	view.open_card_collection(collection_name, cards, true)
	tooltip_card = null
	card_tooltip.hide()


func _on_menu_view_changed(view: Control) -> void:
	# Also runs when Back recreates the game menu.
	if view is GameMenuView:
		view.show_help_menu.connect(_on_help_menu_requested)
		view.show_main_menu.connect(_on_main_menu_requested)
	elif menu_overlay.current_menu == &"time_action":
		var time_stop: Button = view.get_node("%TimeStopButton")
		var borrowed_time: Button = view.get_node("%BorrowedTimeButton")
		var temporal_collapse: Button = view.get_node("%TemporalCollapseButton")
		var time_rewind: Button = view.get_node("%TimeRewindButton")
		time_stop.disabled = not can_use_time_stop
		borrowed_time.disabled = not can_use_borrowed_time
		temporal_collapse.disabled = not can_use_temporal_collapse
		time_rewind.disabled = not can_use_time_rewind
		time_stop.pressed.connect(input_manager.begin_time_stop)
		borrowed_time.pressed.connect(input_manager.begin_borrowed_time)
		temporal_collapse.pressed.connect(input_manager.begin_temporal_collapse)
		time_rewind.pressed.connect(input_manager.begin_time_rewind)
		input_manager.return_to_time_action_menu()
	elif view is TemporalCollapseView:
		view.confirm_temporal_collapse.connect(input_manager.confirm_temporal_collapse)
		view.cancel_action.connect(menu_overlay.go_back)
	elif view is TimeRewindView3D:
		view.rewind_requested.connect(_on_rewind_requested)
		view.card_hovered.connect(show_card_tooltip)
		view.card_unhovered.connect(hide_card_tooltip)
		view.show_history(rewind_history)
	elif view is CardCollectionView:
		view.card_hovered.connect(show_card_tooltip)
		view.card_unhovered.connect(hide_card_tooltip)
		view.tree_exiting.connect(_on_collection_view_exiting.bind(view))


func _on_rewind_requested(player_number: int, slot_index: int, actions_ago: int) -> void:
	await input_manager.confirm_time_rewind(player_number, slot_index, actions_ago)

func _on_menu_exited(menu: StringName) -> void:
	_resume_from_settings()
	if menu in [&"time_action", &"temporal_collapse", &"time_rewind"]:
		input_manager.close_time_action_menu()


func _on_collection_view_exiting(view: CardCollectionView) -> void:
	if is_instance_valid(tooltip_card) and view.is_ancestor_of(tooltip_card):
		tooltip_card = null
		card_tooltip.hide()


func _on_help_menu_requested() -> void:
	menu_overlay.navigate_to(&"how_to_play")


func _on_main_menu_requested() -> void:
	close_menu_overlay()
	get_tree().change_scene_to_file("res://Scenes/title_screen.tscn")


func close_menu_overlay() -> void:
	menu_overlay.close_menu()
	_resume_from_settings()


func _resume_from_settings() -> void:
	if _settings_paused_match:
		_settings_paused_match = false
		get_tree().paused = false


func fade_into_stasis(player_lost: bool) -> void:
	main_hud.hide()
	stasis_result.hide()
	stasis.color.a = 0.0
	stasis.show()
	var fade := create_tween()
	fade.tween_property(stasis, "color:a", 1.0, 6.0)
	await fade.finished
	$Control/Stasis/Result/Options/Message.text = "Your time has run out" if player_lost else "Your opponent's time has run out"
	show_stasis_result()

func show_stasis_result() -> void:
	stasis.show()
	stasis_result.show()
	stasis_restart_button.grab_focus()

func set_attack_buttons_visible(show_buttons: bool):
	player_turn_ui.visible = show_buttons

func set_block_buttons_visible(show_buttons: bool):
	defending_ui.visible = show_buttons

func set_cancel_visible(show_button: bool):
	cancel_button.visible = show_button
	if not show_button:
		close_time_action_overlay()

func create_time_action_clock(action_type: TimeAction, player_number: int, turns: int) -> void:
	var clock: TextureRect = preload("res://Scenes/time_clock.tscn").instantiate()
	var tooltip_format: String
	var player_name = "you" if player_number == Definitions.PLAYER_ONE else "your opponent"
	match action_type:
		TimeAction.TEMPORAL_COLLAPSE:
			clock.texture = preload("res://textures/GameplayTextures/ClockTemporalCollapse.png")
			tooltip_format = "Temporal Collapse: Time collapses on %s in %d turns"
		TimeAction.BORROWED_TIME:
			clock.texture = preload("res://textures/GameplayTextures/ClockBorrowedTime.png")
			tooltip_format = "Borrowed Time: −1 action for %s in %d turns"
	clock.get_node("Turns").text = str(turns)
	clock.set_meta("tooltip_format", tooltip_format)
	clock.tooltip_text = tooltip_format % [player_name, turns]
	time_clock_containers[player_number].add_child(clock)

func decrease_time_action_clocks(player_number: int) -> void:
	var container: HBoxContainer = time_clock_containers[player_number]
	var player_name = "you" if player_number == Definitions.PLAYER_ONE else "your opponent"
	for clock in container.get_children():
		var turns_label: Label = clock.get_node("Turns")
		var turns: int = int(turns_label.text) - 1
		if turns == 0:
			container.remove_child(clock)
			clock.queue_free()
		else:
			turns_label.text = str(turns)
			clock.tooltip_text = clock.get_meta("tooltip_format") % [player_name, turns]

func set_board_history(history: BoardHistory3D) -> void:
	rewind_history = history


func close_time_action_overlay() -> void:
	if menu_overlay.current_menu in [&"time_action", &"temporal_collapse", &"time_rewind"]:
		menu_overlay.close_menu()

func set_piercing_damage(damage: float, show_label: bool) -> void:
	var damage_text: String = str(roundi(damage)) if is_equal_approx(damage, roundf(damage)) else String.num(damage, 2)
	damage_text = "[color=#FF9B63]" + damage_text
	piercing_damage_label.text = damage_text + " piercing damage[/color] remaining"
	piercing_damage_label.visible = show_label


func show_discard_controls(cards_remaining: int) -> void:
	var s = "s" if cards_remaining > 1 else ""
	discard_prompt.text = "Discard %d more card%s" % [cards_remaining, s]
	discard_button.disabled = true
	discard_ui.visible = true


func hide_discard_controls() -> void:
	discard_ui.visible = false
	discard_button.disabled = true


func set_discard_selection(has_selection: bool) -> void:
	discard_button.disabled = not has_selection


func show_card_tooltip(card) -> void:
	tooltip_card = card

	tooltip_name.text = card.display_name
	var description := "[color=#FF9B63]Attack: %d[/color]\n[color=#79EBCB]Block: %d[/color]\n" % [card.attack, card.block]
	const WHILE_ON_BOARD_HEADING := "While on [b][color=#BD9B83]Board[/color][/b]:"
	var while_on_board_description := WHILE_ON_BOARD_HEADING
	if card.adjacency_effects != Vector2i.ZERO:
		while_on_board_description += "\n\t %s: [color=#FF9B63]%+d[/color]/[color=#79EBCB]%+d[/color]" % [Definitions.ADJACENCY_EFFECT_LABEL, card.adjacency_effects.x, card.adjacency_effects.y]
	var effect_names: Array[String] = []
	for effect in Definitions.SpecialEffects.values():
		if effect not in card.special_effects:
			continue
		if effect == Definitions.SpecialEffects.START_TURN:
			var stat_change: Vector2i = card.special_effects[effect]
			var turn_label := Definitions.format_effect(effect, "At start of turn")
			effect_names.append("%s: [color=#FF9B63]%+d[/color]/[color=#79EBCB]%+d[/color]" % [turn_label, stat_change.x, stat_change.y])
			continue
		if effect == Definitions.SpecialEffects.BONUS:
			var num_bonus_actions = card.special_effects[effect]
			var action_label := "+%d action" % num_bonus_actions
			if num_bonus_actions != 1:
				action_label += "s"
			while_on_board_description += "\n\t- " + Definitions.format_effect(effect, action_label)
			continue

		var effect_name: String = Definitions.SpecialEffects.find_key(effect).capitalize()
		effect_names.append(Definitions.format_effect(effect, effect_name))

	if not effect_names.is_empty():
		description += "\n".join(effect_names) + "\n"

	if while_on_board_description != WHILE_ON_BOARD_HEADING:
		description += while_on_board_description + "\n"

	if card.falter_turns_remaining > 0:
		description += Definitions.format_effect(Definitions.SpecialEffects.FALTER, "Faltered")
		description += ": Cannot attack.\nTakes [b]1.5x combat damage[/b]."
	tooltip_description.text = description
	card_tooltip.reset_size()
	card_tooltip.show()
	position_card_tooltip(card)
	# Wrapped labels and containers finish sizing after the text changes.
	position_card_tooltip.call_deferred(card)


func position_card_tooltip(card: Node) -> void:
	if not is_instance_valid(card) or tooltip_card != card:
		return
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var position: Vector2
	if card is Card:
		position = card.get_global_transform_with_canvas().origin
	elif card is Card3D:
		var card_viewport := card.get_viewport()
		var preview := card_viewport.get_parent()
		if preview is SubViewportContainer:
			position = preview.get_global_transform_with_canvas() * (preview.size / 2.0)
		else:
			position = card_viewport.get_camera_3d().unproject_position(card.global_position)
			if preview is TextureRect:
				var local_position: Vector2 = position / card_viewport.get_visible_rect().size * preview.size
				position = preview.get_global_transform_with_canvas() * local_position
	position += Vector2(16, 16)
	position.x = clampf(position.x, 0.0, maxf(0.0, viewport_size.x - card_tooltip.size.x))
	position.y = clampf(position.y, 0.0, maxf(0.0, viewport_size.y - card_tooltip.size.y))
	card_tooltip.global_position = position


func hide_card_tooltip(card: Node) -> void:
	if tooltip_card != card:
		return

	tooltip_card = null
	card_tooltip.hide()

func attacker_attacks(attacker: Card3D, player : int):
	var attacker_label_offset = Vector2(0, attacker.size.y / 2 + 20) if player == Definitions.PLAYER_ONE else Vector2(0, -(attacker.size.y / 2 + 20))
	attacker_status.text = "Attacking!"
	attacker_status.add_theme_color_override("font_color", Color("#FF9B63"))
	attacker_status.global_position = attacker.global_position + attacker_label_offset
	attacker_status.show()

func show_combat_status(card: Card3D, player: int, status_label: Label, message: String) -> void:
	status_label.text = message
	match message:
		"Attacking!":
			status_label.add_theme_color_override("font_color", Color("#FF9B63"))
		"Blocked!":
			status_label.add_theme_color_override("font_color", Color("#79EBCB"))
		_:
			status_label.remove_theme_color_override("font_color")
	status_label.reset_size()

	var sprite: Sprite3D = card.get_node("CardFront")
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var half_height := sprite.get_item_rect().size.y * sprite.pixel_size / 2.0
	var edge_a := camera.unproject_position(sprite.to_global(Vector3(0, half_height, 0)))
	var edge_b := camera.unproject_position(sprite.to_global(Vector3(0, -half_height, 0)))
	var center := camera.unproject_position(sprite.global_position)
	var gap := 5.0
	var label_y := maxf(edge_a.y, edge_b.y) + gap
	if player == Definitions.PLAYER_TWO:
		label_y = minf(edge_a.y, edge_b.y) - gap - status_label.size.y

	status_label.global_position = Vector2(center.x - status_label.size.x / 2.0, label_y)
	status_label.show()
	card.card_death.visible = message == "Destroyed!"

func hide_status_labels():
	attacker_status.text = ""
	defender_status.text = ""
	attacker_status.hide()
	defender_status.hide()


func show_action_selection(mode : InputManager3D.ActionMode) -> void:
	set_attack_buttons_visible(false)
	set_block_buttons_visible(false)
	hide_discard_controls()
	cancel_button.hide()

	if mode not in [InputManager3D.ActionMode.TIME_ACTION_MENU, InputManager3D.ActionMode.TEMPORAL_COLLAPSE_CONFIRMATION, InputManager3D.ActionMode.TIME_REWIND_MENU]:
		close_time_action_overlay()
		
	match mode:
		InputManager3D.ActionMode.CARD_PLACEMENT, InputManager3D.ActionMode.ATTACK:
			cancel_button.show()
		InputManager3D.ActionMode.BLOCK:
			set_block_buttons_visible(true)
		InputManager3D.ActionMode.TIME_ACTION_MENU:
			if menu_overlay.current_menu != &"time_action":
				menu_overlay.open_menu(&"time_action")
		InputManager3D.ActionMode.TIME_STOP:
			cancel_button.show()
		InputManager3D.ActionMode.TEMPORAL_COLLAPSE_CONFIRMATION:
			menu_overlay.navigate_to(&"temporal_collapse")
		InputManager3D.ActionMode.TIME_REWIND_MENU:
			menu_overlay.navigate_to(&"time_rewind")
		InputManager3D.ActionMode.NONE:
			set_attack_buttons_visible(true)

func update_state(game_state):
	var active_player = game_state["active_player"]
	player_turn.text = "Player's Turn" if active_player == Definitions.PLAYER_ONE else "Opponent's Turn"
	player_turn.label_settings.font_color = Color8(0,191,253) if active_player == Definitions.PLAYER_ONE else Color8(251,121,122)

	var num_actions_remaining = game_state["actions_remaining"]
	# Only start_turn supplies this key; never compare a new turn to the old one.
	if "starting_actions" in game_state:
		starting_actions = game_state["starting_actions"]
		previous_actions_remaining = num_actions_remaining
		if actions_remaining_tween:
			actions_remaining_tween.kill()
			actions_remaining_tween = null
		actions_remaining.label_settings.font_color = Color.WHITE

	actions_remaining.text = "Actions Remaining: " + str(num_actions_remaining)
	if not "starting_actions" in game_state:
		actions_remaining_tween = flash_label_color(actions_remaining, actions_remaining_tween, Color("4ea847ff"), Color.RED if num_actions_remaining == 0 else Color.WHITE)

	if "player_hp" in game_state:
		var new_hp: int = game_state["player_hp"]
		var took_damage := previous_player_hp >= 0 and new_hp < previous_player_hp

		player_hp.text = str(new_hp)
		previous_player_hp = new_hp

		if took_damage:
			player_hp_tween = flash_label_color(player_hp, player_hp_tween, Color.RED, Color("#6e2b2b"))
			if not game_state.get("hp_changed_by_time_action", false):
				flash_action_color(Actions.PLAYER_DAMAGE)

	if "opponent_hp" in game_state:
		var new_hp: int = game_state["opponent_hp"]
		var took_damage := previous_opponent_hp >= 0 and new_hp < previous_opponent_hp

		opponent_hp.text = str(new_hp)
		previous_opponent_hp = new_hp

		if took_damage:
			opponent_hp_tween = flash_label_color(opponent_hp, opponent_hp_tween, Color.RED, Color("#6e2b2b")
)
	attack_button.disabled = num_actions_remaining <= 0 or not game_state["has_attack_card"]
	var time_actions_available: bool = game_state["is_player_action_phase"] and not game_state["time_action_taken"] and not game_state["time_actions_disabled"]
	var can_spend_time_action: bool = time_actions_available and num_actions_remaining > 0
	can_use_time_stop = can_spend_time_action
	can_use_borrowed_time = time_actions_available and game_state["borrowed_time_payback"] == -1
	can_use_temporal_collapse = can_spend_time_action and not game_state["collapse_active"]
	can_use_time_rewind = can_spend_time_action
	time_action_button.disabled = not can_use_time_stop and not can_use_borrowed_time

func toggle_attack_buttons():
	player_turn_ui.visible = not player_turn_ui.visible

func toggle_block_buttons():
	defending_ui.visible = not defending_ui.visible

func toggle_cancel_button():
	cancel_button.visible = not cancel_button.visible

func flash_action_color(action: Actions) -> void:
	if action_flash_tween:
		action_flash_tween.kill()

	var tint: Color = ACTION_FLASH_COLORS[action]
	var peak_alpha := tint.a
	tint.a = 0.0
	action_taken_flash.color = tint
	action_taken_flash.show()

	action_flash_tween = create_tween()
	action_flash_tween.tween_property(action_taken_flash, "color:a", peak_alpha, 0.04)
	action_flash_tween.tween_property(action_taken_flash, "color:a", 0.0, 0.71)
	action_flash_tween.tween_callback(action_taken_flash.hide)

func flash_label_color(label : Label, tween: Tween, flash_color: Color = Color.RED, end_color: Color = Color.WHITE):
	if tween:
		tween.kill()

	label.label_settings.font_color = flash_color

	var new_tween := create_tween()
	new_tween.tween_interval(0.5)
	new_tween.tween_callback(
		func():
			label.label_settings.font_color = end_color
	)
	return new_tween

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if not card_tooltip.visible:
		return
	if not is_instance_valid(tooltip_card):
		tooltip_card = null
		card_tooltip.hide()
	elif tooltip_card is Card3D:
		position_card_tooltip(tooltip_card)
