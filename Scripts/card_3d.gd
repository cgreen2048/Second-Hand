class_name Card3D
extends InteractiveElement3D

var definition_id : String
var display_name : String
var base_attack: int = 0
var base_block: int = 0
# Outgoing left/right modifiers, separate from special abilities and received stats.
var adjacency_effects: Vector2i = Vector2i.ZERO
var adjacency_stat_modifier: Vector2i = Vector2i.ZERO
var attack: int:
	get:
		return maxi(0, base_attack + adjacency_stat_modifier.x)
	set(value):
		base_attack = maxi(0, value)
var block: int:
	get:
		return maxi(0, base_block + adjacency_stat_modifier.y)
	set(value):
		base_block = maxi(0, value)
var card_type = null
# Effect type -> magnitude. Each card owns its own mutable collection.
var special_effects: Dictionary[Definitions.SpecialEffects, Variant] = {}
var falter_turns_remaining: int = 0

var player_number: int = 0

var movement_tween : Tween
var stored_position: Vector3:
	set(value):
		stored_position = value
		animate_to_position(value)

@onready var attack_value_label : Label3D = $AttackValue
@onready var block_value_label : Label3D = $BlockValue
@onready var faltered_status_icon: Sprite3D = $Faltered
@onready var deathtouch_icon: Sprite3D = $SpecialEffectsList/Deathtouch
@onready var retaliation_icon: Sprite3D = $SpecialEffectsList/Retaliation
@onready var piercing_icon: Sprite3D = $SpecialEffectsList/Piercing
@onready var falter_icon: Sprite3D = $SpecialEffectsList/Falter
@onready var bonus_icon: Sprite3D = $SpecialEffectsList/Bonus
@onready var start_turn_icon: Sprite3D = $SpecialEffectsList/StartTurn
@onready var adjacency_effects_icon: Sprite3D = $SpecialEffectsList/AdjacencyEffects

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	update_card_labels()
	update_special_effect_indicators()

func update_special_effect_indicators() -> void:
	deathtouch_icon.visible = special_effects.has(Definitions.SpecialEffects.DEATHTOUCH)
	retaliation_icon.visible = special_effects.has(Definitions.SpecialEffects.RETALIATION)
	piercing_icon.visible = special_effects.has(Definitions.SpecialEffects.PIERCING)
	falter_icon.visible = special_effects.has(Definitions.SpecialEffects.FALTER)
	bonus_icon.visible = special_effects.has(Definitions.SpecialEffects.BONUS)
	start_turn_icon.visible = special_effects.has(Definitions.SpecialEffects.START_TURN)
	adjacency_effects_icon.visible = adjacency_effects != Vector2i.ZERO

	var offset := 0.0
	for icon: Sprite3D in $SpecialEffectsList.get_children():
		if icon.visible:
			icon.position.z = offset
			offset += 0.1


func update_card_labels() -> void:
	attack_value_label.text = str(attack)
	block_value_label.text = str(block)
	faltered_status_icon.visible = falter_turns_remaining > 0


#func set_face_down(enabled: bool) -> void:
	#face_down = enabled
	#$CardBack.visible = face_down
	#$KnightCard.visible = not face_down
	#$AttackValue.visible = not face_down
	#$BlockValue.visible = not face_down
	#$SpecialEffectsList.visible = not face_down
	#update_card_labels()


func apply_falter() -> void:
	# Existing Falter cannot be refreshed or stacked.
	if falter_turns_remaining == 0:
		falter_turns_remaining = 2
		update_card_labels()


func setup(id : String, owner : int):
	var definition = Definitions.CARDS[id]

	definition_id = id
	display_name = definition["display_name"]
	attack = definition["attack"]
	block = definition["block"]
	adjacency_effects = definition.get("adjacency_effects", Vector2i.ZERO)
	adjacency_stat_modifier = Vector2i.ZERO
	card_type = definition["card_type"]
	special_effects.assign(definition.get("special_effects", {}))
	falter_turns_remaining = 0
	player_number = owner
	if is_node_ready():
		update_card_labels()
		update_special_effect_indicators()


func take_damage(amount: float) -> bool:
	amount *= get_incoming_damage_multiplier()
	return amount > 0 and amount >= block

func get_incoming_damage_multiplier() -> float:
	return 1.5 if falter_turns_remaining > 0 else 1.0

func get_remaining_piercing_damage(amount: float) -> float:
	var damage_left: float = maxf(0.0, amount - block / get_incoming_damage_multiplier())
	# Fractional absorption must not turn a whole HP result into an extra point.
	return roundf(damage_left) if is_equal_approx(damage_left, roundf(damage_left)) else damage_left

func get_definition_id():
	return definition_id

func get_base_attack():
	return base_attack

func get_base_block():
	return base_block

func animate_to_position(target: Vector3) -> void:
	if movement_tween and movement_tween.is_valid():
		movement_tween.kill()

	movement_tween = create_tween()
	movement_tween.tween_property(self, "global_position", target, 0.2)
