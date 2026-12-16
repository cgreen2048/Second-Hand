class_name CardSlot3D
extends InteractiveElement3D

@onready var attacking_marker : Sprite3D = $AttackingMarker
@onready var blocking_marker : Sprite3D = $BlockingMarker
@onready var time_action_marker : Sprite3D = $TimeActionMarker
@onready var time_stopped_marker: Sprite3D = $TimeStoppedMarker
@onready var time_stopped_label: Label3D = $TimeStoppedMarker/TimeStoppedLabel
@onready var time_rewind_marker: Sprite3D = $TimeRewindMarker
@onready var time_rewind_label: Label3D = $TimeRewindMarker/TimeRewindLabel
@onready var time_flash: MeshInstance3D = $TimeActionFlash
@onready var time_flash_material = time_flash.material_override as StandardMaterial3D

var time_flash_tween: Tween
var card_in_slot : Card3D = null
var index : int
var rewind_actions_remaining: int = 0
var state_before_rewind: Dictionary = {}
var time_stopped : int = 0:
	set(value):
		time_stopped = value
		if is_node_ready():
			refresh_time_stop_display()


func _ready() -> void:
	refresh_time_stop_display()
	refresh_rewind_display()

func refresh_rewind_display(history_preview: bool = false) -> void:
	time_rewind_marker.visible = rewind_actions_remaining > 0 or (history_preview and rewind_actions_remaining == 0)
	time_rewind_label.text = str(rewind_actions_remaining)
	update_status_marker_positions()

func flash_time_effect(tint: Color, duration: float = 0.5) -> void:
	if time_flash_tween:
		time_flash_tween.kill()

	time_flash.material_override = time_flash_material
	time_flash_material.albedo_color = tint
	time_flash.show()

	time_flash_tween = create_tween()
	time_flash_tween.tween_property(time_flash_material, "albedo_color:a", 0.0, duration)
	time_flash_tween.tween_callback(time_flash.hide)


func capture_state() -> Dictionary:
	return {
		"card_definition_id": get_card_definition_id(),
		"card_attack": get_card_base_attack(),
		"card_block": get_card_base_block(),
		"card_falter_turns": get_card_falter_turns(),
		"time_stopped_turns": get_time_stopped_turns(),
	}

func refresh_time_stop_display() -> void:
	time_stopped_marker.visible = time_stopped > 0
	time_stopped_label.text = str(time_stopped)
	update_status_marker_positions()

func update_status_marker_positions() -> void:
	var separation := 0.145 if time_stopped_marker.visible and time_rewind_marker.visible else 0.0
	time_stopped_marker.position.y = separation
	time_rewind_marker.position.y = -separation

func set_blocking_marker(enabled: bool) -> void:
	blocking_marker.visible = enabled

func set_attacking_marker(enabled: bool) -> void:
	attacking_marker.visible = enabled

func set_time_action_marker(enabled: bool) -> void:
	time_action_marker.visible = enabled

func get_card_definition_id():
	if card_in_slot:
		return card_in_slot.get_definition_id()
	return null

func get_card_base_attack():
	if card_in_slot:
		return card_in_slot.get_base_attack()

func get_card_base_block():
	if card_in_slot:
		return card_in_slot.get_base_block()

func get_card_falter_turns():
	if card_in_slot:
		return card_in_slot.falter_turns_remaining
	return 0

func get_time_stopped_turns():
	return time_stopped
