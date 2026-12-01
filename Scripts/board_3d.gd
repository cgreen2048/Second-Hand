class_name Board3D
extends Node3D

@export var p1_card_slots: Array[CardSlot3D]
@export var p2_card_slots: Array[CardSlot3D]

var card_slots: Dictionary[int, Array]


func _ready() -> void:
	card_slots = {
		Definitions.PLAYER_ONE: p1_card_slots,
		Definitions.PLAYER_TWO: p2_card_slots,
	}
	for slots in card_slots.values():
		for index in range(slots.size()):
			slots[index].index = index


func get_slot(player_number: int, slot_index: int) -> CardSlot3D:
	var slots: Array = card_slots.get(player_number, [])
	if slot_index < 0 or slot_index >= slots.size():
		return null
	return slots[slot_index]
