class_name GameManager3D
extends Node3D

@export var board : Board3D
@export var player : Player3D
@export var opponent : Opponent3D
@export var controllers : Dictionary
@onready var participants: Dictionary = {
	1: player,
	2: opponent
}

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if Input.is_action_just_pressed("Space"):
		for i in range(3):
			player.draw_card()
			await get_tree().create_timer(1).timeout
	if Input.is_action_just_pressed("ui_text_backspace"):
		player.discard_card()
